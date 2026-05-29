export type ToconlineJson = Record<string, unknown>;

export type ToconlineSalesDocumentLine = {
  item_type: 'Service';
  description: string;
  quantity: number;
  unit_price: number;
  tax_code: string;
  tax_country_region?: string;
  /**
   * Código do motivo de isenção (apenas quando `tax_code` corresponde a isenção).
   * Ex.: `M16` — Isento art.º 14.º do RITI (intracomunitário B2B).
   */
  exemption_reason?: string;
};
