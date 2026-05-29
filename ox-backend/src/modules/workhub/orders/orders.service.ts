import {
  BadRequestException,
  Injectable,
  NotFoundException,
  Logger,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { PrismaService } from '../../../prisma/prisma.service';
import { CommissionService } from './commission.service';
import { EmailService } from '../../notifications/email.service';
import { CreateOrderDto, UpdateOrderStatusDto } from './dto/create-order.dto';
import Stripe from 'stripe';

type StripeClient = InstanceType<typeof Stripe>;

const ORDER_SELECT = {
  id: true,
  status: true,
  subtotal: true,
  commissionAmt: true,
  supplierReceives: true,
  deliveryFee: true,
  total: true,
  address: true,
  notes: true,
  createdAt: true,
  updatedAt: true,
  supplier: { select: { id: true, companyName: true, logo: true } },
  items: {
    select: {
      id: true,
      name: true,
      quantity: true,
      unitPrice: true,
      total: true,
      material: { select: { id: true, images: true } },
    },
  },
} as const;

const VALID_TRANSITIONS: Record<string, string[]> = {
  PAID: ['CONFIRMED', 'CANCELLED'],
  CONFIRMED: ['PREPARING', 'CANCELLED'],
  PREPARING: ['DISPATCHED'],
  DISPATCHED: ['DELIVERED'],
  DELIVERED: [],
  CANCELLED: [],
  REFUNDED: [],
};

@Injectable()
export class OrdersService {
  private readonly logger = new Logger(OrdersService.name);
  private stripe: StripeClient;

  constructor(
    private prisma: PrismaService,
    private commission: CommissionService,
    private email: EmailService,
    private config: ConfigService,
  ) {
    this.stripe = new Stripe(process.env.STRIPE_SECRET_KEY!);
  }

  private frontendUrl(): string {
    return this.config.get<string>('FRONTEND_MATERIALS_URL') ?? 'https://materials.oxhub.be';
  }

  async create(clientId: string, dto: CreateOrderDto) {
    const cart = await this.prisma.cart.findUnique({
      where: { userId: clientId },
      select: {
        id: true,
        items: {
          select: {
            id: true,
            materialId: true,
            quantity: true,
            unitPrice: true,
            material: { select: { name: true, stock: true, active: true, supplierId: true } },
          },
        },
      },
    });

    if (!cart || cart.items.length === 0) {
      throw new BadRequestException('Carrinho vazio');
    }

    const supplierItems = cart.items.filter(i => i.material.supplierId === dto.supplierId);
    if (supplierItems.length === 0) {
      throw new BadRequestException('Nenhum produto deste fornecedor no carrinho');
    }

    for (const item of supplierItems) {
      if (!item.material.active) throw new BadRequestException(`Produto indisponível: ${item.material.name}`);
      if (item.material.stock < item.quantity) {
        throw new BadRequestException(`Estoque insuficiente: ${item.material.name}`);
      }
    }

    const supplier = await this.prisma.supplier.findUnique({
      where: { id: dto.supplierId },
      select: { id: true, commissionPct: true, stripeAccountId: true, stripeOnboarded: true },
    });
    if (!supplier) throw new NotFoundException('Fornecedor não encontrado');

    const calc = this.commission.calculate(supplierItems, supplier.commissionPct, dto.deliveryFee ?? 0);

    const order = await this.prisma.$transaction(async tx => {
      const created = await tx.order.create({
        data: {
          clientId,
          supplierId: dto.supplierId,
          status: 'PENDING_PAYMENT',
          subtotal: calc.subtotal,
          commissionPct: calc.commissionPct,
          commissionAmt: calc.commissionAmt,
          supplierReceives: calc.supplierReceives,
          deliveryFee: calc.deliveryFee,
          total: calc.total,
          address: dto.address,
          addressDetail: dto.addressDetail,
          notes: dto.notes,
          items: {
            create: supplierItems.map(i => ({
              materialId: i.materialId,
              name: i.material.name,
              quantity: i.quantity,
              unitPrice: i.unitPrice,
              total: Math.round(i.unitPrice * i.quantity * 100) / 100,
            })),
          },
        },
        select: ORDER_SELECT,
      });

      // Decrement stock
      for (const item of supplierItems) {
        await tx.material.update({
          where: { id: item.materialId },
          data: { stock: { decrement: item.quantity } },
        });
      }

      return created;
    });

    // Create Stripe PaymentIntent
    let clientSecret: string | null = null;
    try {
      const amountCents = Math.round(calc.total * 100);
      const commissionCents = Math.round(calc.commissionAmt * 100);

      const intentData: Parameters<StripeClient['paymentIntents']['create']>[0] = {
        amount: amountCents,
        currency: process.env.STRIPE_CHARGE_CURRENCY ?? 'eur',
        metadata: { orderId: order.id },
      };

      if (supplier.stripeAccountId && supplier.stripeOnboarded) {
        intentData.application_fee_amount = commissionCents;
        intentData.transfer_data = { destination: supplier.stripeAccountId };
      }

      const intent = await this.stripe.paymentIntents.create(intentData);
      await this.prisma.order.update({
        where: { id: order.id },
        data: { stripePaymentId: intent.id },
      });
      clientSecret = intent.client_secret;
    } catch (err) {
      this.logger.warn(`Stripe PaymentIntent falhou para order ${order.id}: ${(err as Error).message}`);
    }

    // Email de confirmação para o cliente
    try {
      const client = await this.prisma.user.findUnique({
        where: { id: clientId },
        select: { email: true, name: true },
      });
      if (client) {
        await this.email.sendMarketplaceOrderCreated({
          to: client.email,
          clientName: client.name,
          orderId: order.id,
          supplierName: order.supplier.companyName,
          total: order.total,
          orderUrl: `${this.frontendUrl()}/conta/pedidos/${order.id}`,
        });
      }
    } catch (err) {
      this.logger.warn(`Email de pedido criado falhou: ${(err as Error).message}`);
    }

    return { order, clientSecret };
  }

  async findByClient(clientId: string, page = 1, limit = 20) {
    const skip = (page - 1) * limit;
    const [items, total] = await Promise.all([
      this.prisma.order.findMany({
        where: { clientId },
        select: ORDER_SELECT,
        orderBy: { createdAt: 'desc' },
        skip,
        take: limit,
      }),
      this.prisma.order.count({ where: { clientId } }),
    ]);
    return { items, total, page, limit };
  }

  async findOne(id: string, userId: string, isAdmin: boolean) {
    const order = await this.prisma.order.findUnique({ where: { id }, select: { ...ORDER_SELECT, clientId: true } });
    if (!order) throw new NotFoundException('Pedido não encontrado');
    if (!isAdmin && order.clientId !== userId) {
      const supplier = await this.prisma.supplier.findUnique({ where: { userId }, select: { id: true } });
      if (!supplier || order.supplier.id !== supplier.id) {
        throw new BadRequestException('Sem permissão');
      }
    }
    return order;
  }

  async updateStatus(id: string, userId: string, dto: UpdateOrderStatusDto, isAdmin: boolean) {
    const order = await this.prisma.order.findUnique({
      where: { id },
      select: { id: true, status: true, supplierId: true },
    });
    if (!order) throw new NotFoundException('Pedido não encontrado');

    if (!isAdmin) {
      const supplier = await this.prisma.supplier.findUnique({ where: { userId }, select: { id: true } });
      if (!supplier || supplier.id !== order.supplierId) {
        throw new BadRequestException('Sem permissão');
      }
    }

    const allowed = VALID_TRANSITIONS[order.status] ?? [];
    if (!allowed.includes(dto.status)) {
      throw new BadRequestException(`Transição inválida: ${order.status} → ${dto.status}`);
    }

    const updated = await this.prisma.order.update({
      where: { id },
      data: { status: dto.status as any, ...(dto.status === 'DELIVERED' ? { deliveredAt: new Date() } : {}) },
      select: { id: true, status: true, updatedAt: true, clientId: true },
    });

    // Email ao cliente para estados relevantes
    const NOTIFY_STATUSES = ['CONFIRMED', 'PREPARING', 'DISPATCHED', 'DELIVERED', 'CANCELLED'];
    if (NOTIFY_STATUSES.includes(dto.status)) {
      try {
        const client = await this.prisma.user.findUnique({
          where: { id: updated.clientId },
          select: { email: true, name: true },
        });
        if (client) {
          await this.email.sendMarketplaceOrderStatusChanged({
            to: client.email,
            clientName: client.name,
            orderId: id,
            newStatus: dto.status,
            orderUrl: `${this.frontendUrl()}/conta/pedidos/${id}`,
          });
        }
      } catch (err) {
        this.logger.warn(`Email de mudança de estado falhou: ${(err as Error).message}`);
      }
    }

    return { id: updated.id, status: updated.status, updatedAt: updated.updatedAt };
  }

  async confirmDelivery(id: string, userId: string, photoUrl: string) {
    const supplier = await this.prisma.supplier.findUnique({ where: { userId }, select: { id: true } });
    const order = await this.prisma.order.findUnique({ where: { id }, select: { id: true, supplierId: true, status: true } });
    if (!order) throw new NotFoundException('Pedido não encontrado');
    if (!supplier || order.supplierId !== supplier.id) throw new BadRequestException('Sem permissão');
    if (order.status !== 'DISPATCHED') throw new BadRequestException('Pedido precisa estar DISPATCHED');

    return this.prisma.order.update({
      where: { id },
      data: { status: 'DELIVERED', deliveredAt: new Date(), deliveryPhoto: photoUrl },
      select: { id: true, status: true, deliveredAt: true },
    });
  }

  async findBySupplier(supplierId: string, userId: string, isAdmin: boolean, page = 1, limit = 20) {
    if (!isAdmin) {
      const supplier = await this.prisma.supplier.findUnique({ where: { userId }, select: { id: true } });
      if (!supplier || supplier.id !== supplierId) throw new BadRequestException('Sem permissão');
    }
    const skip = (page - 1) * limit;
    const [items, total] = await Promise.all([
      this.prisma.order.findMany({
        where: { supplierId },
        select: ORDER_SELECT,
        orderBy: { createdAt: 'desc' },
        skip,
        take: limit,
      }),
      this.prisma.order.count({ where: { supplierId } }),
    ]);
    return { items, total, page, limit };
  }

  async findAll(page = 1, limit = 20, status?: string) {
    const skip = (page - 1) * limit;
    const where = status ? { status: status as any } : {};
    const [items, total] = await Promise.all([
      this.prisma.order.findMany({
        where,
        select: { ...ORDER_SELECT, clientId: true },
        orderBy: { createdAt: 'desc' },
        skip,
        take: limit,
      }),
      this.prisma.order.count({ where }),
    ]);
    return { items, total, page, limit };
  }

  async handleStripeWebhook(rawBody: Buffer, signature: string) {
    const secret = process.env.STRIPE_WEBHOOK_SECRET!;
    let event: ReturnType<StripeClient['webhooks']['constructEvent']>;

    try {
      event = this.stripe.webhooks.constructEvent(rawBody, signature, secret);
    } catch (err) {
      throw new BadRequestException('Webhook signature inválida');
    }

    if (event.type === 'payment_intent.succeeded') {
      const intent = event.data.object as any;
      const orderId = intent.metadata?.orderId;
      if (orderId) {
        await this.prisma.order.updateMany({
          where: { stripePaymentId: intent.id, status: 'PENDING_PAYMENT' },
          data: { status: 'PAID', stripeTransferId: (intent as any).transfer ?? undefined },
        });
        this.logger.log(`Pedido ${orderId} marcado como PAID`);

        // Email ao fornecedor
        try {
          const order = await this.prisma.order.findUnique({
            where: { id: orderId },
            select: {
              total: true,
              supplierReceives: true,
              clientId: true,
              supplier: { select: { email: true, companyName: true } },
            },
          });
          if (order) {
            const client = await this.prisma.user.findUnique({
              where: { id: order.clientId },
              select: { name: true },
            });
            await this.email.sendMarketplaceOrderPaidToSupplier({
              to: order.supplier.email,
              supplierName: order.supplier.companyName,
              orderId,
              clientName: client?.name ?? 'Cliente',
              total: order.total,
              supplierReceives: order.supplierReceives,
              orderUrl: `${this.frontendUrl()}/loja/pedidos/${orderId}`,
            });
          }
        } catch (err) {
          this.logger.warn(`Email de pedido pago ao fornecedor falhou: ${(err as Error).message}`);
        }
      }
    }

    return { received: true };
  }
}
