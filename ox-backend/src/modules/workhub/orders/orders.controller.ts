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
  Headers,
} from '@nestjs/common';
import type { RawBodyRequest } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiQuery, ApiTags } from '@nestjs/swagger';
import { OrdersService } from './orders.service';
import { CreateOrderDto, UpdateOrderStatusDto } from './dto/create-order.dto';
import { JwtAuthGuard } from '../../../common/guards/jwt-auth.guard';
import { RolesGuard } from '../../../common/guards/roles.guard';
import { Roles } from '../../../common/decorators/roles.decorator';
import { Public } from '../../../common/decorators/public.decorator';

@ApiTags('workhub/orders')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('workhub/orders')
export class OrdersController {
  constructor(private readonly service: OrdersService) {}

  @Post()
  @ApiOperation({ summary: 'Criar pedido a partir do carrinho' })
  create(@Req() req: any, @Body() dto: CreateOrderDto) {
    return this.service.create(req.user.id, dto);
  }

  @Get()
  @ApiOperation({ summary: 'Pedidos do cliente autenticado' })
  @ApiQuery({ name: 'page', required: false })
  findMyOrders(@Req() req: any, @Query('page') page?: string) {
    return this.service.findByClient(req.user.id, Number(page) || 1);
  }

  @Get('admin')
  @UseGuards(RolesGuard)
  @Roles('admin')
  @ApiOperation({ summary: 'Todos os pedidos (admin)' })
  @ApiQuery({ name: 'page', required: false })
  @ApiQuery({ name: 'status', required: false })
  findAll(@Query('page') page?: string, @Query('status') status?: string) {
    return this.service.findAll(Number(page) || 1, 20, status);
  }

  @Get('supplier/:supplierId')
  @ApiOperation({ summary: 'Pedidos recebidos por um fornecedor' })
  @ApiQuery({ name: 'page', required: false })
  findBySupplier(
    @Req() req: any,
    @Param('supplierId') supplierId: string,
    @Query('page') page?: string,
  ) {
    const isAdmin = req.user?.role === 'admin';
    return this.service.findBySupplier(supplierId, req.user.id, isAdmin, Number(page) || 1);
  }

  @Get(':id')
  @ApiOperation({ summary: 'Detalhe do pedido' })
  findOne(@Req() req: any, @Param('id') id: string) {
    return this.service.findOne(id, req.user.id, req.user.role === 'admin');
  }

  @Patch(':id/status')
  @ApiOperation({ summary: 'Fornecedor/admin atualiza status do pedido' })
  updateStatus(@Req() req: any, @Param('id') id: string, @Body() dto: UpdateOrderStatusDto) {
    return this.service.updateStatus(id, req.user.id, dto, req.user.role === 'admin');
  }

  @Post(':id/confirm-delivery')
  @ApiOperation({ summary: 'Confirmar entrega com foto' })
  confirmDelivery(@Req() req: any, @Param('id') id: string, @Body() body: { photoUrl: string }) {
    return this.service.confirmDelivery(id, req.user.id, body.photoUrl);
  }

  @Post('stripe/webhook')
  @Public()
  @ApiOperation({ summary: 'Webhook Stripe para confirmação de pagamento' })
  stripeWebhook(
    @Req() req: RawBodyRequest<any>,
    @Headers('stripe-signature') sig: string,
  ) {
    return this.service.handleStripeWebhook(req.rawBody, sig);
  }
}
