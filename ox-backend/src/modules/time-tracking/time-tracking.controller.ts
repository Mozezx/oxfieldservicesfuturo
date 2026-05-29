import {
  Controller,
  Post,
  Get,
  Param,
  Body,
  Request,
  UseGuards,
} from '@nestjs/common';
import { ApiTags, ApiBearerAuth, ApiOperation } from '@nestjs/swagger';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { TimeTrackingService } from './time-tracking.service';
import { StartSessionDto } from './dto/start-session.dto';
import { AppendSegmentDto } from './dto/append-segment.dto';
import { GeofenceEventBatchDto } from './dto/geofence-event.dto';
import { LocationPingBatchDto } from './dto/location-ping-batch.dto';
import { CloseSessionDto } from './dto/close-session.dto';

@ApiTags('TimeTracking')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('time-tracking')
export class TimeTrackingController {
  constructor(private readonly svc: TimeTrackingService) {}

  @Post('phases/:phaseId/sessions')
  @ApiOperation({ summary: 'Abre ou recupera sessão ativa da fase' })
  startSession(@Param('phaseId') phaseId: string, @Request() req: any, @Body() dto: StartSessionDto) {
    return this.svc.startSession(phaseId, req.user.id, dto);
  }

  @Post('sessions/:sessionId/segments')
  @ApiOperation({ summary: 'Cria ou fecha segmento (idempotente)' })
  appendSegment(@Param('sessionId') sessionId: string, @Request() req: any, @Body() dto: AppendSegmentDto) {
    return this.svc.appendSegment(sessionId, req.user.id, dto);
  }

  @Post('sessions/:sessionId/geofence-events')
  @ApiOperation({ summary: 'Registra eventos de geofence (em lote)' })
  recordGeofenceEvents(
    @Param('sessionId') sessionId: string,
    @Request() req: any,
    @Body() dto: GeofenceEventBatchDto,
  ) {
    return this.svc.recordGeofenceEvents(sessionId, req.user.id, dto);
  }

  @Post('sessions/:sessionId/location-pings')
  @ApiOperation({ summary: 'Envia batch de pings GPS' })
  recordLocationPings(
    @Param('sessionId') sessionId: string,
    @Request() req: any,
    @Body() dto: LocationPingBatchDto,
  ) {
    return this.svc.recordLocationPings(sessionId, req.user.id, dto);
  }

  @Post('sessions/:sessionId/close')
  @ApiOperation({ summary: 'Fecha sessão manualmente' })
  closeSession(@Param('sessionId') sessionId: string, @Body() dto: CloseSessionDto) {
    return this.svc.closeSession(sessionId, dto.reason);
  }

  @Get('phases/:phaseId/time-summary')
  @ApiOperation({ summary: 'Resumo de tempo da fase (totalMs, isRunning, pauseCount)' })
  getTimeSummary(@Param('phaseId') phaseId: string) {
    return this.svc.getTimeSummary(phaseId);
  }

  @Get('phases/:phaseId/sessions')
  @ApiOperation({ summary: 'Lista sessões com segmentos (admin)' })
  listSessions(@Param('phaseId') phaseId: string) {
    return this.svc.listSessions(phaseId);
  }

  @Get('sessions/:sessionId/timeline')
  @ApiOperation({ summary: 'Timeline cronológica de segmentos + geofence events' })
  getSessionTimeline(@Param('sessionId') sessionId: string) {
    return this.svc.getSessionTimeline(sessionId);
  }
}
