import { Body, Controller, Get, Param, Post, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { CategoriesService } from './categories.service';
import { CreateCategoryDto } from './dto/create-category.dto';
import { JwtAuthGuard } from '../../../common/guards/jwt-auth.guard';
import { RolesGuard } from '../../../common/guards/roles.guard';
import { Roles } from '../../../common/decorators/roles.decorator';
import { Public } from '../../../common/decorators/public.decorator';

@ApiTags('workhub/categories')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('workhub/categories')
export class CategoriesController {
  constructor(private readonly service: CategoriesService) {}

  @Get()
  @Public()
  @ApiOperation({ summary: 'Listar todas as categorias com subcategorias (público)' })
  findAll() {
    return this.service.findAll();
  }

  @Get(':slug')
  @Public()
  @ApiOperation({ summary: 'Detalhe de categoria por slug (público)' })
  findBySlug(@Param('slug') slug: string) {
    return this.service.findBySlug(slug);
  }

  @Post()
  @UseGuards(RolesGuard)
  @Roles('admin')
  @ApiOperation({ summary: 'Admin cria categoria' })
  create(@Body() dto: CreateCategoryDto) {
    return this.service.create(dto);
  }
}
