/**
 * Resolução do regime de IVA para uma fatura, baseado em país do cliente,
 * estado de sujeito passivo e validação VIES.
 *
 * Cobrança PT → IVA PT 23%
 * UE B2B com VIES válido → Autoliquidação (reverse charge), IVA 0%, M16
 * UE B2C → IVA PT 23% (regra geral; OSS fora do scope inicial)
 * Fora UE → Exportação, IVA 0%, M05
 */

export type VatRegime =
  | { kind: 'pt_normal'; taxCode: string; taxCountryRegion: string }
  | {
      kind: 'eu_reverse_charge';
      taxCode: 'ISE';
      taxCountryRegion: string;
      exemptionReason: string;
    }
  | { kind: 'eu_b2c'; taxCode: string; taxCountryRegion: string }
  | {
      kind: 'export';
      taxCode: 'ISE';
      taxCountryRegion: string;
      exemptionReason: string;
    };

export type ResolveVatInput = {
  clientCountry: string;
  clientIsBusiness: boolean;
  vatValid: boolean | null;
  /** Default `'NOR'` para PT (IVA normal 23%). */
  defaultPtTaxCode?: string;
  /** Default `'M16'` (Isento art.º 14.º do RITI). */
  intraEuExemptionReason?: string;
  /** Default `'M05'` (Exportação). */
  exportExemptionReason?: string;
};

const EU_MEMBER_STATES: ReadonlySet<string> = new Set([
  'AT', 'BE', 'BG', 'CY', 'CZ', 'DE', 'DK', 'EE', 'ES', 'FI', 'FR',
  'GR', 'HR', 'HU', 'IE', 'IT', 'LT', 'LU', 'LV', 'MT', 'NL', 'PL',
  'PT', 'RO', 'SE', 'SI', 'SK',
]);

export function resolveVatRegime(input: ResolveVatInput): VatRegime {
  const country = input.clientCountry.toUpperCase();
  const ptTaxCode = input.defaultPtTaxCode ?? 'NOR';
  const intraEu = input.intraEuExemptionReason ?? 'M16';
  const exportReason = input.exportExemptionReason ?? 'M05';

  if (country === 'PT') {
    return { kind: 'pt_normal', taxCode: ptTaxCode, taxCountryRegion: 'PT' };
  }

  if (EU_MEMBER_STATES.has(country)) {
    if (input.clientIsBusiness && input.vatValid === true) {
      return {
        kind: 'eu_reverse_charge',
        taxCode: 'ISE',
        taxCountryRegion: country,
        exemptionReason: intraEu,
      };
    }
    return { kind: 'eu_b2c', taxCode: ptTaxCode, taxCountryRegion: 'PT' };
  }

  return {
    kind: 'export',
    taxCode: 'ISE',
    taxCountryRegion: country,
    exemptionReason: exportReason,
  };
}

export function describeRegime(r: VatRegime): string {
  switch (r.kind) {
    case 'pt_normal':
      return 'IVA Portugal (regra geral)';
    case 'eu_reverse_charge':
      return 'Autoliquidação — UE intracomunitário (reverse charge)';
    case 'eu_b2c':
      return 'IVA Portugal (B2C UE)';
    case 'export':
      return 'Exportação (fora da UE)';
  }
}
