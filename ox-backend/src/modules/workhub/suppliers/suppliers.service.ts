import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { PrismaService } from '../../../prisma/prisma.service';
import { CreateSupplierDto } from './dto/create-supplier.dto';
import { UpdateSupplierDto } from './dto/update-supplier.dto';
import Stripe from 'stripe';

type StripeClient = InstanceType<typeof Stripe>;

@Injectable()
export class SuppliersService {
  private stripe: StripeClient;

  constructor(private prisma: PrismaService) {
    this.stripe = new Stripe(process.env.STRIPE_SECRET_KEY!);
  }

  async create(userId: string, dto: CreateSupplierDto) {
    const existing = await this.prisma.supplier.findUnique({ where: { userId } });
    if (existing) throw new BadRequestException('Usuário já possui um perfil de fornecedor');

    return this.prisma.supplier.create({
      data: { userId, ...dto },
      select: {
        id: true,
        companyName: true,
        email: true,
        status: true,
        createdAt: true,
      },
    });
  }

  async findAll(page = 1, limit = 20, status?: string) {
    const skip = (page - 1) * limit;
    const where = status ? { status: status as any } : {};

    const [items, total] = await Promise.all([
      this.prisma.supplier.findMany({
        where,
        select: {
          id: true,
          companyName: true,
          email: true,
          city: true,
          logo: true,
          status: true,
          commissionPct: true,
          stripeOnboarded: true,
          createdAt: true,
          _count: { select: { materials: true, orders: true } },
        },
        orderBy: { createdAt: 'desc' },
        skip,
        take: limit,
      }),
      this.prisma.supplier.count({ where }),
    ]);

    return { items, total, page, limit };
  }

  async findOne(id: string) {
    const supplier = await this.prisma.supplier.findUnique({
      where: { id },
      select: {
        id: true,
        companyName: true,
        vatNumber: true,
        email: true,
        phone: true,
        address: true,
        city: true,
        description: true,
        logo: true,
        status: true,
        commissionPct: true,
        stripeAccountId: true,
        stripeOnboarded: true,
        createdAt: true,
        updatedAt: true,
        _count: { select: { materials: true, orders: true } },
      },
    });
    if (!supplier) throw new NotFoundException('Fornecedor não encontrado');
    return supplier;
  }

  async findByUser(userId: string) {
    const supplier = await this.prisma.supplier.findUnique({
      where: { userId },
      select: {
        id: true,
        companyName: true,
        email: true,
        status: true,
        commissionPct: true,
        stripeOnboarded: true,
        logo: true,
        city: true,
        description: true,
      },
    });
    if (!supplier) throw new NotFoundException('Perfil de fornecedor não encontrado');
    return supplier;
  }

  async update(id: string, userId: string, dto: UpdateSupplierDto, isAdmin: boolean) {
    const supplier = await this.prisma.supplier.findUnique({ where: { id } });
    if (!supplier) throw new NotFoundException('Fornecedor não encontrado');
    if (!isAdmin && supplier.userId !== userId) {
      throw new BadRequestException('Sem permissão para editar este fornecedor');
    }

    const data: any = { ...dto };
    if (!isAdmin) delete data.commissionPct;

    return this.prisma.supplier.update({
      where: { id },
      data,
      select: { id: true, companyName: true, status: true, updatedAt: true },
    });
  }

  async approve(id: string) {
    const supplier = await this.prisma.supplier.findUnique({ where: { id } });
    if (!supplier) throw new NotFoundException('Fornecedor não encontrado');
    return this.prisma.supplier.update({
      where: { id },
      data: { status: 'APPROVED' },
      select: { id: true, status: true },
    });
  }

  async reject(id: string) {
    const supplier = await this.prisma.supplier.findUnique({ where: { id } });
    if (!supplier) throw new NotFoundException('Fornecedor não encontrado');
    return this.prisma.supplier.update({
      where: { id },
      data: { status: 'REJECTED' },
      select: { id: true, status: true },
    });
  }

  async getEarnings(id: string, supplierId: string, isAdmin: boolean) {
    const supplier = await this.prisma.supplier.findUnique({ where: { id } });
    if (!supplier) throw new NotFoundException('Fornecedor não encontrado');
    if (!isAdmin && supplier.id !== supplierId) {
      throw new BadRequestException('Sem permissão');
    }

    const orders = await this.prisma.order.findMany({
      where: { supplierId: id, status: { in: ['PAID', 'CONFIRMED', 'PREPARING', 'DISPATCHED', 'DELIVERED'] as any } },
      select: {
        id: true,
        subtotal: true,
        commissionAmt: true,
        supplierReceives: true,
        status: true,
        createdAt: true,
      },
      orderBy: { createdAt: 'desc' },
      take: 100,
    });

    const totalReceived = orders.reduce((s, o) => s + o.supplierReceives, 0);
    const totalCommission = orders.reduce((s, o) => s + o.commissionAmt, 0);

    return { orders, totalReceived, totalCommission, orderCount: orders.length };
  }

  async startStripeOnboarding(userId: string) {
    const supplier = await this.prisma.supplier.findUnique({ where: { userId } });
    if (!supplier) throw new NotFoundException('Perfil de fornecedor não encontrado');
    if (supplier.status !== 'APPROVED') {
      throw new BadRequestException('Fornecedor precisa estar aprovado para conectar conta bancária');
    }

    let accountId = supplier.stripeAccountId;

    if (!accountId) {
      const account = await this.stripe.accounts.create({
        type: 'express',
        email: supplier.email,
        metadata: { supplierId: supplier.id },
        capabilities: { transfers: { requested: true }, card_payments: { requested: true } },
      });
      accountId = account.id;
      await this.prisma.supplier.update({
        where: { id: supplier.id },
        data: { stripeAccountId: accountId },
      });
    }

    const base = process.env.APP_URL ?? 'http://localhost:3000';
    const link = await this.stripe.accountLinks.create({
      account: accountId,
      refresh_url: `${base}/workhub/suppliers/stripe/callback?refresh=true`,
      return_url: `${base}/workhub/suppliers/stripe/callback`,
      type: 'account_onboarding',
    });

    return { url: link.url };
  }

  async handleStripeCallback(userId: string) {
    const supplier = await this.prisma.supplier.findUnique({ where: { userId } });
    if (!supplier?.stripeAccountId) throw new NotFoundException('Conta Stripe não encontrada');

    const account = await this.stripe.accounts.retrieve(supplier.stripeAccountId);
    const onboarded = account.details_submitted === true;

    await this.prisma.supplier.update({
      where: { id: supplier.id },
      data: { stripeOnboarded: onboarded },
    });

    return { stripeOnboarded: onboarded };
  }
}
