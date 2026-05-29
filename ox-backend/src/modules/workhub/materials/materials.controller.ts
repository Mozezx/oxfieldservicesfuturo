import {
  Body,
  Controller,
  Delete,
  Get,
  Param,
  Patch,
  Post,
  Query,
  Req,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiQuery, ApiTags } from '@nestjs/swagger';
import { MaterialsService } from './materials.service';
import { CreateMaterialDto } from './dto/create-material.dto';
import { UpdateMaterialDto, UpdateStockDto } from './dto/update-material.dto';
import { JwtAuthGuard } from '../../../common/guards/jwt-auth.guard';
import { Public } from '../../../common/decorators/public.decorator';

@ApiTags('workhub/materials')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('workhub/materials')
export class MaterialsController {
  constructor(private readonly service: MaterialsService) {}

  @Get()
  @Public()
  @ApiOperation({ summary: 'Catálogo público com filtros' })
  @ApiQuery({ name: 'categoryId', required: false })
  @ApiQuery({ name: 'supplierId', required: false })
  @ApiQuery({ name: 'minPrice', required: false })
  @ApiQuery({ name: 'maxPrice', required: false })
  @ApiQuery({ name: 'brand', required: false })
  @ApiQuery({ name: 'search', required: false })
  @ApiQuery({ name: 'featured', required: false })
  @ApiQuery({ name: 'page', required: false })
  @ApiQuery({ name: 'limit', required: false })
  findAll(
    @Query('categoryId') categoryId?: string,
    @Query('supplierId') supplierId?: string,
    @Query('minPrice') minPrice?: string,
    @Query('maxPrice') maxPrice?: string,
    @Query('brand') brand?: string,
    @Query('search') search?: string,
    @Query('featured') featured?: string,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    return this.service.findAll({
      categoryId,
      supplierId,
      minPrice: minPrice ? Number(minPrice) : undefined,
      maxPrice: maxPrice ? Number(maxPrice) : undefined,
      brand,
      search,
      featured: featured === 'true' ? true : featured === 'false' ? false : undefined,
      page: Number(page) || 1,
      limit: Number(limit) || 20,
    });
  }

  @Get('supplier/:supplierId')
  @Public()
  @ApiOperation({ summary: 'Produtos de um fornecedor' })
  findBySupplier(
    @Param('supplierId') supplierId: string,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    return this.service.findBySupplier(supplierId, Number(page) || 1, Number(limit) || 20);
  }

  @Get(':id')
  @Public()
  @ApiOperation({ summary: 'Detalhe do produto (público)' })
  findOne(@Param('id') id: string) {
    return this.service.findOne(id);
  }

  @Post()
  @ApiOperation({ summary: 'Fornecedor cadastra produto' })
  create(@Req() req: any, @Body() dto: CreateMaterialDto) {
    return this.service.create(req.user.id, dto);
  }

  @Patch(':id')
  @ApiOperation({ summary: 'Fornecedor atualiza produto' })
  update(@Req() req: any, @Param('id') id: string, @Body() dto: UpdateMaterialDto) {
    return this.service.update(id, req.user.id, dto, req.user.role === 'admin');
  }

  @Delete(':id')
  @ApiOperation({ summary: 'Fornecedor desativa produto' })
  remove(@Req() req: any, @Param('id') id: string) {
    return this.service.remove(id, req.user.id, req.user.role === 'admin');
  }

  @Patch(':id/stock')
  @ApiOperation({ summary: 'Atualizar estoque' })
  updateStock(@Req() req: any, @Param('id') id: string, @Body() dto: UpdateStockDto) {
    return this.service.updateStock(id, req.user.id, dto, req.user.role === 'admin');
  }

  @Post(':id/images')
  @ApiOperation({ summary: 'Adicionar fotos ao produto (URLs do Supabase Storage)' })
  addImages(@Req() req: any, @Param('id') id: string, @Body() body: { urls: string[] }) {
    return this.service.addImages(id, req.user.id, body.urls, req.user.role === 'admin');
  }
}
