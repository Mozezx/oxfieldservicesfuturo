import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { PrismaModule } from '../../prisma/prisma.module';
import { CacheModule } from '../../cache/cache.module';
import { NotificationsModule } from '../notifications/notifications.module';
import { ToconlineConfig } from './toconline.config';
import { ToconlineAuthService } from './toconline-auth.service';
import { ToconlineClientService } from './toconline-client.service';
import { ToconlineSalesDocumentService } from './toconline-sales-document.service';
import { ToconlineFiscalService } from './toconline-fiscal.service';
import { ToconlineListener } from './toconline.listener';
import { VatValidationService } from './vat-validation.service';

@Module({
  imports: [ConfigModule, PrismaModule, CacheModule, NotificationsModule],
  providers: [
    ToconlineConfig,
    ToconlineAuthService,
    ToconlineClientService,
    ToconlineSalesDocumentService,
    ToconlineFiscalService,
    ToconlineListener,
    VatValidationService,
  ],
  exports: [
    ToconlineConfig,
    ToconlineAuthService,
    ToconlineFiscalService,
    ToconlineSalesDocumentService,
    VatValidationService,
  ],
})
export class ToconlineModule {}
