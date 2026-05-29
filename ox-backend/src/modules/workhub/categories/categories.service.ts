import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../../../prisma/prisma.service';
import { CreateCategoryDto } from './dto/create-category.dto';

@Injectable()
export class CategoriesService {
  constructor(private prisma: PrismaService) {}

  async findAll() {
    return this.prisma.materialCategory.findMany({
      where: { active: true, parentId: null },
      select: {
        id: true,
        name: true,
        slug: true,
        icon: true,
        sortOrder: true,
        children: {
          where: { active: true },
          select: { id: true, name: true, slug: true, icon: true, sortOrder: true },
          orderBy: { sortOrder: 'asc' },
        },
        _count: { select: { materials: true } },
      },
      orderBy: { sortOrder: 'asc' },
    });
  }

  async findBySlug(slug: string) {
    const category = await this.prisma.materialCategory.findUnique({
      where: { slug },
      select: {
        id: true,
        name: true,
        slug: true,
        icon: true,
        active: true,
        children: {
          where: { active: true },
          select: { id: true, name: true, slug: true, icon: true },
          orderBy: { sortOrder: 'asc' },
        },
      },
    });
    if (!category) throw new NotFoundException('Categoria não encontrada');
    return category;
  }

  async create(dto: CreateCategoryDto) {
    return this.prisma.materialCategory.create({
      data: dto,
      select: { id: true, name: true, slug: true },
    });
  }
}
