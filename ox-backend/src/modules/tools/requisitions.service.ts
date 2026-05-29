import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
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
      productCode: true,
      productName: true,
      quantity: true,
      unitPrice: true,
      lineTotal: true,
    },
  },
} as const;

@Injectable()
export class RequisitionsService {
  constructor(private prisma: PrismaService) {}

  async create(userId: string, dto: CreateRequisitionDto) {
    const worker = await this.prisma.worker.findUnique({
      where: { userId },
      select: { id: true },
    });
    if (!worker) throw new NotFoundException('Worker não encontrado');
    if (!dto.items.length) throw new BadRequestException('Carrinho vazio');

    return this.prisma.toolRequisition.create({
      data: {
        workerId: worker.id,
        notes: dto.notes,
        items: {
          create: dto.items.map((i) => ({
            productCode: i.productCode,
            productName: i.productName,
            quantity: i.quantity,
            unitPrice: i.unitPrice,
            lineTotal: Math.round(i.unitPrice * i.quantity * 100) / 100,
          })),
        },
      },
      select: REQUISITION_SELECT,
    });
  }

  async findByWorker(userId: string, page = 1, limit = 20) {
    const worker = await this.prisma.worker.findUnique({
      where: { userId },
      select: { id: true },
    });
    if (!worker) throw new NotFoundException('Worker não encontrado');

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

  async findOne(id: string, userId: string, isAdmin: boolean) {
    const req = await this.prisma.toolRequisition.findUnique({
      where: { id },
      select: { ...REQUISITION_SELECT, worker: { select: { id: true, userId: true, user: { select: { id: true, name: true, email: true, avatarUrl: true } } } } },
    });
    if (!req) throw new NotFoundException('Requisição não encontrada');

    if (!isAdmin && req.worker.userId !== userId) {
      throw new BadRequestException('Sem permissão');
    }
    return req;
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
