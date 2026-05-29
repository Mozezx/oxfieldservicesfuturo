import { Injectable, Logger } from '@nestjs/common';
import { CacheService } from '../../cache/cache.service';

/**
 * Estados-membros da UE (códigos ISO-3166 alpha-2) onde aplicamos
 * autoliquidação intracomunitária quando o cliente é sujeito passivo.
 *
 * Nota: VIES usa "EL" para a Grécia em vez de "GR" — fazemos o mapeamento
 * na chamada à API.
 */
const EU_MEMBER_STATES: ReadonlySet<string> = new Set([
  'AT', 'BE', 'BG', 'CY', 'CZ', 'DE', 'DK', 'EE', 'ES', 'FI', 'FR',
  'GR', 'HR', 'HU', 'IE', 'IT', 'LT', 'LU', 'LV', 'MT', 'NL', 'PL',
  'PT', 'RO', 'SE', 'SI', 'SK',
]);

const VIES_REST_URL =
  'https://ec.europa.eu/taxation_customs/vies/rest-api/check-vat-number';

export type VatCheckResult = {
  /** true=válido, false=inválido, null=não verificado ou VIES indisponível. */
  valid: boolean | null;
  /** Nome do titular reportado pelo Estado-membro. */
  name: string | null;
  /** Mensagem técnica para debug. */
  message: string | null;
  /** Indica se foi servido a partir da cache (24h). */
  cached: boolean;
};

type ViesRestResponse = {
  countryCode?: string;
  vatNumber?: string;
  valid?: boolean;
  name?: string;
  address?: string;
  requestDate?: string;
  userError?: string;
};

@Injectable()
export class VatValidationService {
  private readonly logger = new Logger(VatValidationService.name);

  constructor(private readonly cache: CacheService) {}

  /**
   * Devolve true se o país é Estado-membro da UE (para efeitos de
   * autoliquidação intracomunitária).
   */
  isEUMember(countryCode: string | null | undefined): boolean {
    if (!countryCode) return false;
    return EU_MEMBER_STATES.has(countryCode.toUpperCase());
  }

  /**
   * Separa prefixo de país (ex.: `BE0123456789` → `{country: "BE", number: "0123456789"}`).
   * Se não houver prefixo, usa o país fornecido. Remove espaços, pontos e traços.
   */
  normalizeVat(
    vat: string,
    fallbackCountry: string,
  ): { countryCode: string; vatNumber: string } {
    const cleaned = vat.replace(/[\s.\-]/g, '').toUpperCase();
    if (cleaned.length > 2 && /^[A-Z]{2}/.test(cleaned)) {
      return {
        countryCode: cleaned.slice(0, 2),
        vatNumber: cleaned.slice(2),
      };
    }
    return {
      countryCode: fallbackCountry.toUpperCase(),
      vatNumber: cleaned,
    };
  }

  /**
   * Valida um VAT EU contra o VIES. Cache de 24h em Redis (quando disponível).
   *
   * Robustez: se a API VIES estiver indisponível, devolve `valid: null` (não
   * bloqueia o fluxo — o chamador decide se confia ou não).
   */
  async check(
    countryCode: string,
    vatNumber: string,
  ): Promise<VatCheckResult> {
    const ms = countryCode.toUpperCase() === 'GR' ? 'EL' : countryCode.toUpperCase();
    const number = vatNumber.replace(/[\s.\-]/g, '').toUpperCase();
    if (!ms || !number) {
      return { valid: null, name: null, message: 'país ou VAT em falta', cached: false };
    }

    const cacheKey = `vies:${ms}:${number}`;
    let cached = true;
    const result = await this.cache.cacheGet<VatCheckResult>(cacheKey, 24 * 60 * 60, async () => {
      cached = false;
      return this.fetchFromVies(ms, number);
    });
    return { ...result, cached };
  }

  private async fetchFromVies(ms: string, number: string): Promise<VatCheckResult> {
    try {
      const controller = new AbortController();
      const timeoutId = setTimeout(() => controller.abort(), 10_000);
      const res = await fetch(VIES_REST_URL, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', Accept: 'application/json' },
        body: JSON.stringify({ countryCode: ms, vatNumber: number }),
        signal: controller.signal,
      });
      clearTimeout(timeoutId);
      if (!res.ok) {
        this.logger.warn(`VIES HTTP ${res.status} para ${ms}${number}`);
        return { valid: null, name: null, message: `VIES HTTP ${res.status}`, cached: false };
      }
      const body = (await res.json()) as ViesRestResponse;
      if (typeof body.valid !== 'boolean') {
        return {
          valid: null,
          name: null,
          message: body.userError ?? 'VIES sem resposta válida',
          cached: false,
        };
      }
      return {
        valid: body.valid,
        name: typeof body.name === 'string' ? body.name.trim() || null : null,
        message: null,
        cached: false,
      };
    } catch (e) {
      const msg = e instanceof Error ? e.message : String(e);
      this.logger.warn(`VIES erro: ${msg}`);
      return { valid: null, name: null, message: msg, cached: false };
    }
  }
}
