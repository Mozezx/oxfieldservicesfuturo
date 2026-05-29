import { Controller, Get, Query, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { RolesGuard } from '../../common/guards/roles.guard';
import { Roles } from '../../common/decorators/roles.decorator';
import { DispatchService } from './dispatch.service';
import { DispatchQueryDto } from './dto/dispatch-query.dto';

@ApiTags('Dispatch')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard, RolesGuard)
@Controller('dispatch')
export class DispatchController {
  constructor(private readonly dispatchService: DispatchService) {}

  @Get()
  @Roles('admin')
  @ApiOperation({
    summary: 'Board do Dispatch Console',
    description:
      'Retorna workers disponíveis, fases agrupadas por worker e fases sem worker, filtradas pelo intervalo de data/view.',
  })
  getBoard(@Query() query: DispatchQueryDto) {
    return this.dispatchService.getBoard(query);
  }
}
