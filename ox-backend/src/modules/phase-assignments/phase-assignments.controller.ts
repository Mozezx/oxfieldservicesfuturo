import { Body, Controller, Delete, Param, Patch, Post, Req, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { RolesGuard } from '../../common/guards/roles.guard';
import { Roles } from '../../common/decorators/roles.decorator';
import { PhaseAssignmentsService } from './phase-assignments.service';
import { PhaseAssignmentRole } from '@prisma/client';

@ApiTags('Phase Assignments')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard, RolesGuard)
@Controller('projects/:projectId/phases/:phaseId')
export class PhaseAssignmentsController {
  constructor(private readonly service: PhaseAssignmentsService) {}

  @Post('assign-crew')
  @Roles('admin')
  assignCrew(
    @Param('projectId') projectId: string,
    @Param('phaseId') phaseId: string,
    @Body() body: {
      crewId: string;
      leadWorkerId?: string;
      scheduledStartAt?: string | null;
      scheduledEndAt?: string | null;
    },
    @Req() req: any,
  ) {
    return this.service.assignCrew(projectId, phaseId, body, req.user?.id ?? req.headers['x-user-id']);
  }

  @Post('members')
  @Roles('admin')
  addMember(
    @Param('projectId') projectId: string,
    @Param('phaseId') phaseId: string,
    @Body() body: { workerId: string; role?: PhaseAssignmentRole },
    @Req() req: any,
  ) {
    return this.service.addMember(projectId, phaseId, body, req.user?.id ?? req.headers['x-user-id']);
  }

  @Delete('members/:workerId')
  @Roles('admin')
  removeMember(
    @Param('projectId') projectId: string,
    @Param('phaseId') phaseId: string,
    @Param('workerId') workerId: string,
    @Body() body: { leadWorkerId?: string },
    @Req() req: any,
  ) {
    return this.service.removeMember(projectId, phaseId, workerId, body, req.user?.id ?? req.headers['x-user-id']);
  }

  @Patch('lead')
  @Roles('admin')
  setLead(
    @Param('projectId') projectId: string,
    @Param('phaseId') phaseId: string,
    @Body() body: { workerId: string },
    @Req() req: any,
  ) {
    return this.service.setLead(projectId, phaseId, body, req.user?.id ?? req.headers['x-user-id']);
  }
}
