import {
  Body,
  Controller,
  Get,
  Param,
  Patch,
  Post,
  Query,
  Req,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiQuery, ApiTags } from '@nestjs/swagger';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { RolesGuard } from '../../common/guards/roles.guard';
import { Roles } from '../../common/decorators/roles.decorator';
import { RequisitionsService } from './requisitions.service';
import { CreateRequisitionDto, ReviewRequisitionDto } from './dto/create-requisition.dto';

@ApiTags('tools/requisitions')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard, RolesGuard)
@Controller('tools/requisitions')
export class RequisitionsController {
  constructor(private readonly service: RequisitionsService) {}

  @Post()
  @Roles('worker')
  @ApiOperation({ summary: 'Worker cria pedido de compra' })
  create(@Req() req: any, @Body() dto: CreateRequisitionDto) {
    return this.service.create(req.user.id, dto);
  }

  @Get()
  @Roles('worker')
  @ApiOperation({ summary: 'Meus pedidos de compra' })
  @ApiQuery({ name: 'page', required: false })
  findMine(@Req() req: any, @Query('page') page?: string) {
    return this.service.findByWorker(req.user.id, Number(page) || 1);
  }

  @Get('admin')
  @Roles('admin')
  @ApiOperation({ summary: 'Todos os pedidos (admin)' })
  @ApiQuery({ name: 'page', required: false })
  @ApiQuery({ name: 'status', required: false })
  findAll(@Query('page') page?: string, @Query('status') status?: string) {
    return this.service.findAll(Number(page) || 1, 20, status);
  }

  @Get(':id')
  @Roles('admin', 'worker')
  @ApiOperation({ summary: 'Detalhe do pedido' })
  findOne(@Req() req: any, @Param('id') id: string) {
    return this.service.findOne(id, req.user.id, req.user.role === 'admin');
  }

  @Patch(':id/review')
  @Roles('admin')
  @ApiOperation({ summary: 'Admin aprova ou rejeita pedido' })
  review(@Req() req: any, @Param('id') id: string, @Body() dto: ReviewRequisitionDto) {
    return this.service.review(id, req.user.id, dto);
  }

  @Patch(':id/delivered')
  @Roles('admin')
  @ApiOperation({ summary: 'Marcar pedido como entregue' })
  markDelivered(@Param('id') id: string) {
    return this.service.markDelivered(id);
  }
}
