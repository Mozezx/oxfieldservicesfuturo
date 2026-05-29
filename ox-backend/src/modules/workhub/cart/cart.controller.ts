import {
  Body,
  Controller,
  Delete,
  Get,
  Param,
  Patch,
  Post,
  Req,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { CartService } from './cart.service';
import { AddCartItemDto, UpdateCartItemDto } from './dto/cart.dto';
import { JwtAuthGuard } from '../../../common/guards/jwt-auth.guard';

@ApiTags('workhub/cart')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('workhub/cart')
export class CartController {
  constructor(private readonly service: CartService) {}

  @Get()
  @ApiOperation({ summary: 'Carrinho do usuário autenticado' })
  getCart(@Req() req: any) {
    return this.service.getCart(req.user.id);
  }

  @Get('summary')
  @ApiOperation({ summary: 'Resumo do carrinho (subtotal, comissão)' })
  getSummary(@Req() req: any) {
    return this.service.getSummary(req.user.id);
  }

  @Post('items')
  @ApiOperation({ summary: 'Adicionar item ao carrinho' })
  addItem(@Req() req: any, @Body() dto: AddCartItemDto) {
    return this.service.addItem(req.user.id, dto);
  }

  @Patch('items/:id')
  @ApiOperation({ summary: 'Alterar quantidade do item' })
  updateItem(@Req() req: any, @Param('id') id: string, @Body() dto: UpdateCartItemDto) {
    return this.service.updateItem(req.user.id, id, dto);
  }

  @Delete('items/:id')
  @ApiOperation({ summary: 'Remover item do carrinho' })
  removeItem(@Req() req: any, @Param('id') id: string) {
    return this.service.removeItem(req.user.id, id);
  }

  @Delete()
  @ApiOperation({ summary: 'Limpar carrinho' })
  clearCart(@Req() req: any) {
    return this.service.clearCart(req.user.id);
  }
}
