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
import { SuppliersService } from './suppliers.service';
import { CreateSupplierDto } from './dto/create-supplier.dto';
import { UpdateSupplierDto } from './dto/update-supplier.dto';
import { JwtAuthGuard } from '../../../common/guards/jwt-auth.guard';
import { RolesGuard } from '../../../common/guards/roles.guard';
import { Roles } from '../../../common/decorators/roles.decorator';
import { Public } from '../../../common/decorators/public.decorator';

@ApiTags('workhub/suppliers')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('workhub/suppliers')
export class SuppliersController {
  constructor(private readonly service: SuppliersService) {}

  @Post()
  @ApiOperation({ summary: 'Fornecedor se cadastra' })
  create(@Req() req: any, @Body() dto: CreateSupplierDto) {
    return this.service.create(req.user.id, dto);
  }

  @Get()
  @Public()
  @ApiOperation({ summary: 'Listar fornecedores aprovados (público) ou todos (admin)' })
  @ApiQuery({ name: 'page', required: false })
  @ApiQuery({ name: 'limit', required: false })
  @ApiQuery({ name: 'status', required: false })
  findAll(
    @Req() req: any,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
    @Query('status') status?: string,
  ) {
    const isAdmin = req.user?.role === 'admin';
    const resolvedStatus = isAdmin ? status : 'APPROVED';
    return this.service.findAll(Number(page) || 1, Number(limit) || 20, resolvedStatus);
  }

  @Get('me')
  @ApiOperation({ summary: 'Perfil do fornecedor autenticado' })
  getMe(@Req() req: any) {
    return this.service.findByUser(req.user.id);
  }

  @Get('stripe/callback')
  @ApiOperation({ summary: 'Callback do onboarding Stripe Connect' })
  stripeCallback(@Req() req: any) {
    return this.service.handleStripeCallback(req.user.id);
  }

  @Post('stripe/onboard')
  @ApiOperation({ summary: 'Iniciar onboarding Stripe Connect Express' })
  stripeOnboard(@Req() req: any) {
    return this.service.startStripeOnboarding(req.user.id);
  }

  @Get(':id')
  @Public()
  @ApiOperation({ summary: 'Perfil público do fornecedor' })
  findOne(@Param('id') id: string) {
    return this.service.findOne(id);
  }

  @Patch(':id')
  @ApiOperation({ summary: 'Atualizar dados do fornecedor' })
  update(@Req() req: any, @Param('id') id: string, @Body() dto: UpdateSupplierDto) {
    const isAdmin = req.user?.role === 'admin';
    return this.service.update(id, req.user.id, dto, isAdmin);
  }

  @Post(':id/approve')
  @UseGuards(RolesGuard)
  @Roles('admin')
  @ApiOperation({ summary: 'Admin aprova fornecedor' })
  approve(@Param('id') id: string) {
    return this.service.approve(id);
  }

  @Post(':id/reject')
  @UseGuards(RolesGuard)
  @Roles('admin')
  @ApiOperation({ summary: 'Admin recusa fornecedor' })
  reject(@Param('id') id: string) {
    return this.service.reject(id);
  }

  @Get(':id/earnings')
  @ApiOperation({ summary: 'Extrato de repasses do fornecedor' })
  getEarnings(@Req() req: any, @Param('id') id: string) {
    const isAdmin = req.user?.role === 'admin';
    const supplierId = req.user.supplier?.id;
    return this.service.getEarnings(id, supplierId, isAdmin);
  }
}
