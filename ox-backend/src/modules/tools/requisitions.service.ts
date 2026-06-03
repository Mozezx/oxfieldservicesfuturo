import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import { CreateRequisitionDto, ReviewRequisitionDto } from './dto/create-requisition.dto';

const REQUISITION_SELECT = {
  id: true,
  status: true,
  notes: true,
  reviewedAt: true,
  createdAt: true,
  updatedAt: true,
  worker: {
    select: {
      id: true,
      user: { select: { id: true, name: true, email: true, avatarUrl: true } },
    },
  },
  reviewedBy: { select: { id: true, name: true } },
  items: {
    select: {
      id: true,
      toolId: true,
      productCode: true,
      productName: true,
      quantity: true,
      unitPrice: true,
      lineTotal: true,
    },
  },
} as const;

type ResolvedItem = {
  toolId: string | null;
  productCode: string | null;
  productName: string;
  quantity: number;
  unitPrice: number;
  lineTotal: number;
};

@Injectable()
export class RequisitionsService {
  constructor(private prisma: PrismaService) {}

  /** Aceita id Prisma do User ou authId Supabase (JWT pode expor ambos). */
  private async resolveWorker(userKey: string) {
    const user = await this.prisma.user.findFirst({
      where: { OR: [{ id: userKey }, { authId: userKey }] },
      select: { id: true, worker: { select: { id: true } } },
    });
    if (!user?.worker) throw new NotFoundException('Worker não encontrado');
    return user.worker;
  }

  private decimalEquals(a: Prisma.Decimal | number | null, b: number): boolean {
    if (a == null) return b === 0;
    return Math.abs(Number(a) - b) < 0.005;
  }

  private async resolveItems(dto: CreateRequisitionDto): Promise<ResolvedItem[]> {
    const resolved: ResolvedItem[] = [];

    for (const item of dto.items) {
      let tool: {
        id: string;
        name: string;
        productCode: string | null;
        price: Prisma.Decimal | null;
        stock: number;
        active: boolean;
      } | null = null;

      if (item.toolId) {
        tool = await this.prisma.tool.findUnique({
          where: { id: item.toolId },
          select: {
            id: true,
            name: true,
            productCode: true,
            price: true,
            stock: true,
            active: true,
          },
        });
        if (!tool) {
          throw new BadRequestException(`Produto não encontrado: ${item.toolId}`);
        }
        if (!tool.active) {
          throw new BadRequestException(`Produto indisponível: ${tool.name}`);
        }
        if (tool.stock < item.quantity) {
          throw new BadRequestException(
            `Stock insuficiente para "${tool.name}" (disponível: ${tool.stock})`,
          );
        }
        if (tool.price != null && !this.decimalEquals(tool.price, item.unitPrice)) {
          throw new BadRequestException(
            `Preço desatualizado para "${tool.name}". Atualize o carrinho.`,
          );
        }
      }

      const productName = tool?.name ?? item.productName.trim();
      const productCode = item.productCode ?? tool?.productCode ?? null;
      const unitPrice = tool?.price != null ? Number(tool.price) : item.unitPrice;
      const lineTotal = Math.round(unitPrice * item.quantity * 100) / 100;

      resolved.push({
        toolId: tool?.id ?? item.toolId ?? null,
        productCode,
        productName,
        quantity: item.quantity,
        unitPrice,
        lineTotal,
      });
    }

    return resolved;
  }

  async create(userKey: string, dto: CreateRequisitionDto) {
    const worker = await this.resolveWorker(userKey);
    if (!dto.items.length) throw new BadRequestException('Carrinho vazio');

    const items = await this.resolveItems(dto);

    return this.prisma.toolRequisition.create({
      data: {
        workerId: worker.id,
        notes: dto.notes,
        items: {
          create: items.map((i) => ({
            toolId: i.toolId,
            productCode: i.productCode,
            productName: i.productName,
            quantity: i.quantity,
            unitPrice: i.unitPrice,
            lineTotal: i.lineTotal,
          })),
        },
      },
      select: REQUISITION_SELECT,
    });
  }

  async findByWorker(userKey: string, page = 1, limit = 20) {
    const worker = await this.resolveWorker(userKey);

    const skip = (page - 1) * limit;
    const [items, total] = await Promise.all([
      this.prisma.toolRequisition.findMany({
        where: { workerId: worker.id },
        select: REQUISITION_SELECT,
        orderBy: { createdAt: 'desc' },
        skip,
        take: limit,
      }),
      this.prisma.toolRequisition.count({ where: { workerId: worker.id } }),
    ]);
    return { items, total, page, limit };
  }

  async findAll(page = 1, limit = 20, status?: string) {
    const skip = (page - 1) * limit;
    const where = status ? { status: status as any } : {};
    const [items, total] = await Promise.all([
      this.prisma.toolRequisition.findMany({
        where,
        select: REQUISITION_SELECT,
        orderBy: { createdAt: 'desc' },
        skip,
        take: limit,
      }),
      this.prisma.toolRequisition.count({ where }),
    ]);
    return { items, total, page, limit };
  }

  async findOne(id: string, userKey: string, isAdmin: boolean) {
    const req = await this.prisma.toolRequisition.findUnique({
      where: { id },
      select: {
        ...REQUISITION_SELECT,
        worker: {
          select: {
            id: true,
            userId: true,
            user: { select: { id: true, name: true, email: true, avatarUrl: true } },
          },
        },
      },
    });
    if (!req) throw new NotFoundException('Requisição não encontrada');

    if (!isAdmin) {
      const worker = await this.resolveWorker(userKey);
      if (req.worker.id !== worker.id) {
        throw new BadRequestException('Sem permissão');
      }
    }
    return req;
  }

  private async decrementStockForRequisition(requisitionId: string) {
    const items = await this.prisma.toolRequisitionItem.findMany({
      where: { requisitionId, toolId: { not: null } },
      select: { toolId: true, quantity: true },
    });

    for (const item of items) {
      if (!item.toolId) continue;
      const updated = await this.prisma.tool.updateMany({
        where: { id: item.toolId, stock: { gte: item.quantity } },
        data: { stock: { decrement: item.quantity } },
      });
      if (updated.count === 0) {
        throw new BadRequestException(
          'Stock insuficiente para aprovar o pedido. Verifique o inventário.',
        );
      }
    }
  }

  async review(id: string, reviewerId: string, dto: ReviewRequisitionDto) {
    const req = await this.prisma.toolRequisition.findUnique({
      where: { id },
      select: { id: true, status: true },
    });
    if (!req) throw new NotFoundException('Requisição não encontrada');
    if (req.status !== 'PENDING_APPROVAL') {
      throw new BadRequestException(`Não pode rever uma requisição com status ${req.status}`);
    }

    if (dto.status === 'APPROVED') {
      await this.decrementStockForRequisition(id);
    }

    return this.prisma.toolRequisition.update({
      where: { id },
      data: {
        status: dto.status,
        notes: dto.notes ?? undefined,
        reviewedAt: new Date(),
        reviewedById: reviewerId,
      },
      select: REQUISITION_SELECT,
    });
  }

  async markDelivered(id: string) {
    const req = await this.prisma.toolRequisition.findUnique({
      where: { id },
      select: { id: true, status: true },
    });
    if (!req) throw new NotFoundException('Requisição não encontrada');
    if (req.status !== 'APPROVED') {
      throw new BadRequestException('Apenas requisições aprovadas podem ser marcadas como entregues');
    }

    return this.prisma.toolRequisition.update({
      where: { id },
      data: { status: 'DELIVERED' },
      select: { id: true, status: true, updatedAt: true },
    });
  }
}
