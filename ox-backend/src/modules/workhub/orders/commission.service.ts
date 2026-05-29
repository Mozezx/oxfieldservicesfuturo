import { Injectable } from '@nestjs/common';

export interface CommissionResult {
  subtotal: number;
  commissionPct: number;
  commissionAmt: number;
  supplierReceives: number;
  deliveryFee: number;
  total: number;
}

@Injectable()
export class CommissionService {
  calculate(
    items: Array<{ unitPrice: number; quantity: number }>,
    commissionPct: number,
    deliveryFee = 0,
  ): CommissionResult {
    const subtotal = items.reduce((s, i) => s + i.unitPrice * i.quantity, 0);
    const commissionAmt = Math.round(subtotal * (commissionPct / 100) * 100) / 100;
    const supplierReceives = Math.round((subtotal - commissionAmt) * 100) / 100;
    const total = Math.round((subtotal + deliveryFee) * 100) / 100;

    return {
      subtotal: Math.round(subtotal * 100) / 100,
      commissionPct,
      commissionAmt,
      supplierReceives,
      deliveryFee,
      total,
    };
  }
}
