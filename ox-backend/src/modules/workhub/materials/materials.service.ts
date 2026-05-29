import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { PrismaService } from '../../../prisma/prisma.service';
import { CreateMaterialDto } from './dto/create-material.dto';
import { UpdateMaterialDto, UpdateStockDto } from './dto/update-material.dto';

const MATERIAL_SELECT = {
  id: true,
  name: true,
  slug: true,
  description: true,
  brand: true,
  unit: true,
  price: true,
  priceOld: true,
  stock: true,
  images: true,
  specs: true,
  active: true,
  featured: true,
  createdAt: true,
  supplier: { select: { id: true, companyName: true, logo: true, city: true } },
  category: { select: { id: true, name: true, slug: true } },
} as const;

@Injectable()
export class MaterialsService {
  constructor(private prisma: PrismaService) {}

  async findAll(opts: {
    categoryId?: string;
    supplierId?: string;
    minPrice?: number;
    maxPrice?: number;
    brand?: string;
    search?: string;
    featured?: boolean;
    page?: number;
    limit?: number;
  }) {
    const { page = 1, limit = 20 } = opts;
    const skip = (page - 1) * limit;

    const where: any = { active: true };
    if (opts.categoryId) where.categoryId = opts.categoryId;
    if (opts.supplierId) where.supplierId = opts.supplierId;
    if (opts.brand) where.brand = { contains: opts.brand, mode: 'insensitive' };
    if (opts.featured !== undefined) where.featured = opts.featured;
    if (opts.search) where.name = { contains: opts.search, mode: 'insensitive' };
    if (opts.minPrice !== undefined || opts.maxPrice !== undefined) {
      where.price = {};
      if (opts.minPrice !== undefined) where.price.gte = opts.minPrice;
      if (opts.maxPrice !== undefined) where.price.lte = opts.maxPrice;
    }

    const [items, total] = await Promise.all([
      this.prisma.material.findMany({
        where,
        select: MATERIAL_SELECT,
        orderBy: { createdAt: 'desc' },
        skip,
        take: limit,
      }),
      this.prisma.material.count({ where }),
    ]);

    return { items, total, page, limit };
  }

  async findOne(id: string) {
    const material = await this.prisma.material.findUnique({
      where: { id },
      select: { ...MATERIAL_SELECT, sku: true, stockAlert: true, updatedAt: true },
    });
    if (!material) throw new NotFoundException('Produto não encontrado');
    return material;
  }

  async findBySupplier(supplierId: string, page = 1, limit = 20) {
    const skip = (page - 1) * limit;
    const [items, total] = await Promise.all([
      this.prisma.material.findMany({
        where: { supplierId },
        select: { ...MATERIAL_SELECT, sku: true, stockAlert: true },
        orderBy: { createdAt: 'desc' },
        skip,
        take: limit,
      }),
      this.prisma.material.count({ where: { supplierId } }),
    ]);
    return { items, total, page, limit };
  }

  async create(userId: string, dto: CreateMaterialDto) {
    const supplier = await this.prisma.supplier.findUnique({
      where: { userId },
      select: { id: true, status: true },
    });
    if (!supplier) throw new BadRequestException('Perfil de fornecedor não encontrado');
    if (supplier.status !== 'APPROVED') {
      throw new BadRequestException('Fornecedor precisa estar aprovado para cadastrar produtos');
    }

    return this.prisma.material.create({
      data: { supplierId: supplier.id, ...dto },
      select: { id: true, name: true, slug: true, price: true },
    });
  }

  async update(id: string, userId: string, dto: UpdateMaterialDto, isAdmin: boolean) {
    const material = await this.prisma.material.findUnique({
      where: { id },
      select: { id: true, supplier: { select: { userId: true } } },
    });
    if (!material) throw new NotFoundException('Produto não encontrado');
    if (!isAdmin && material.supplier.userId !== userId) {
      throw new BadRequestException('Sem permissão para editar este produto');
    }

    return this.prisma.material.update({
      where: { id },
      data: dto as any,
      select: { id: true, name: true, updatedAt: true },
    });
  }

  async remove(id: string, userId: string, isAdmin: boolean) {
    const material = await this.prisma.material.findUnique({
      where: { id },
      select: { id: true, supplier: { select: { userId: true } } },
    });
    if (!material) throw new NotFoundException('Produto não encontrado');
    if (!isAdmin && material.supplier.userId !== userId) {
      throw new BadRequestException('Sem permissão para remover este produto');
    }

    return this.prisma.material.update({
      where: { id },
      data: { active: false },
      select: { id: true },
    });
  }

  async updateStock(id: string, userId: string, dto: UpdateStockDto, isAdmin: boolean) {
    const material = await this.prisma.material.findUnique({
      where: { id },
      select: { id: true, supplier: { select: { userId: true } } },
    });
    if (!material) throw new NotFoundException('Produto não encontrado');
    if (!isAdmin && material.supplier.userId !== userId) {
      throw new BadRequestException('Sem permissão');
    }

    return this.prisma.material.update({
      where: { id },
      data: dto,
      select: { id: true, stock: true, active: true },
    });
  }

  async addImages(id: string, userId: string, urls: string[], isAdmin: boolean) {
    const material = await this.prisma.material.findUnique({
      where: { id },
      select: { id: true, images: true, supplier: { select: { userId: true } } },
    });
    if (!material) throw new NotFoundException('Produto não encontrado');
    if (!isAdmin && material.supplier.userId !== userId) {
      throw new BadRequestException('Sem permissão');
    }

    return this.prisma.material.update({
      where: { id },
      data: { images: [...material.images, ...urls] },
      select: { id: true, images: true },
    });
  }
}
