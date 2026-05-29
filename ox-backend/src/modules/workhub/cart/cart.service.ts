import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { PrismaService } from '../../../prisma/prisma.service';
import { AddCartItemDto, UpdateCartItemDto } from './dto/cart.dto';

const CART_SELECT = {
  id: true,
  items: {
    select: {
      id: true,
      quantity: true,
      unitPrice: true,
      material: {
        select: {
          id: true,
          name: true,
          slug: true,
          images: true,
          price: true,
          stock: true,
          active: true,
          unit: true,
          supplier: { select: { id: true, companyName: true } },
        },
      },
    },
  },
} as const;

@Injectable()
export class CartService {
  constructor(private prisma: PrismaService) {}

  private async getOrCreateCart(userId: string) {
    return this.prisma.cart.upsert({
      where: { userId },
      create: { userId },
      update: {},
      select: { id: true },
    });
  }

  async getCart(userId: string) {
    const cart = await this.prisma.cart.findUnique({
      where: { userId },
      select: CART_SELECT,
    });

    if (!cart) return { id: null, items: [], summary: this.buildSummary([]) };

    return { ...cart, summary: this.buildSummary(cart.items as any[]) };
  }

  async addItem(userId: string, dto: AddCartItemDto) {
    const material = await this.prisma.material.findUnique({
      where: { id: dto.materialId },
      select: { id: true, price: true, stock: true, active: true, name: true },
    });
    if (!material) throw new NotFoundException('Produto não encontrado');
    if (!material.active) throw new BadRequestException('Produto indisponível');
    if (material.stock < dto.quantity) {
      throw new BadRequestException(`Estoque insuficiente (disponível: ${material.stock})`);
    }

    const cart = await this.getOrCreateCart(userId);

    const existing = await this.prisma.cartItem.findFirst({
      where: { cartId: cart.id, materialId: dto.materialId },
    });

    if (existing) {
      const newQty = existing.quantity + dto.quantity;
      if (material.stock < newQty) {
        throw new BadRequestException(`Estoque insuficiente (disponível: ${material.stock})`);
      }
      return this.prisma.cartItem.update({
        where: { id: existing.id },
        data: { quantity: newQty },
        select: { id: true, quantity: true, unitPrice: true },
      });
    }

    return this.prisma.cartItem.create({
      data: { cartId: cart.id, materialId: dto.materialId, quantity: dto.quantity, unitPrice: material.price },
      select: { id: true, quantity: true, unitPrice: true },
    });
  }

  async updateItem(userId: string, itemId: string, dto: UpdateCartItemDto) {
    const item = await this.prisma.cartItem.findUnique({
      where: { id: itemId },
      select: { id: true, cart: { select: { userId: true } }, material: { select: { stock: true } } },
    });
    if (!item) throw new NotFoundException('Item não encontrado');
    if (item.cart.userId !== userId) throw new BadRequestException('Sem permissão');
    if (item.material.stock < dto.quantity) {
      throw new BadRequestException(`Estoque insuficiente (disponível: ${item.material.stock})`);
    }

    return this.prisma.cartItem.update({
      where: { id: itemId },
      data: { quantity: dto.quantity },
      select: { id: true, quantity: true },
    });
  }

  async removeItem(userId: string, itemId: string) {
    const item = await this.prisma.cartItem.findUnique({
      where: { id: itemId },
      select: { id: true, cart: { select: { userId: true } } },
    });
    if (!item) throw new NotFoundException('Item não encontrado');
    if (item.cart.userId !== userId) throw new BadRequestException('Sem permissão');

    await this.prisma.cartItem.delete({ where: { id: itemId } });
    return { removed: true };
  }

  async clearCart(userId: string) {
    const cart = await this.prisma.cart.findUnique({ where: { userId }, select: { id: true } });
    if (cart) {
      await this.prisma.cartItem.deleteMany({ where: { cartId: cart.id } });
    }
    return { cleared: true };
  }

  async getSummary(userId: string) {
    const cart = await this.prisma.cart.findUnique({
      where: { userId },
      select: {
        items: {
          select: {
            quantity: true,
            unitPrice: true,
            material: {
              select: {
                supplierId: true,
                supplier: { select: { commissionPct: true } },
              },
            },
          },
        },
      },
    });

    if (!cart) return this.buildSummary([]);
    return this.buildSummary(cart.items as any[]);
  }

  private buildSummary(items: Array<{ quantity: number; unitPrice: number; material?: { supplier?: { commissionPct?: number } } }>) {
    const subtotal = items.reduce((s, i) => s + i.unitPrice * i.quantity, 0);
    const commissionPct = items[0]?.material?.supplier?.commissionPct ?? 12;
    const commissionAmt = subtotal * (commissionPct / 100);
    const supplierReceives = subtotal - commissionAmt;
    return {
      itemCount: items.reduce((s, i) => s + i.quantity, 0),
      subtotal: Math.round(subtotal * 100) / 100,
      commissionAmt: Math.round(commissionAmt * 100) / 100,
      supplierReceives: Math.round(supplierReceives * 100) / 100,
    };
  }
}
