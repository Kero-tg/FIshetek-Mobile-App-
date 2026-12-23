import { describe, expect, it } from 'vitest';
import {
  resolveHydrationTarget,
  resolvePlanThresholds,
} from '../../src/config/clinicalDefaults.js';
import { parsePagination, formatPaginated } from '../../src/utils/pagination.js';
import { getLocalDateString, localDateTimeToUtc } from '../../src/utils/timezone.js';

describe('clinicalDefaults & utilities', () => {
  it('falls back to medical defaults when follow_up_plans columns are null', () => {
    const resolved = resolvePlanThresholds(
      { glucose_high: 260, spo2_critical_low: null },
      new Set(['Diabetes'])
    );
    expect(resolved.glucose_high).toBe(260);
    expect(resolved.glucose_critical_low).toBe(54);
    expect(resolved.glucose_low).toBe(70);
    expect(resolved.tir_high).toBe(180);
    expect(resolved.spo2_critical_low).toBe(90);
    expect(resolved.bp_systolic_low).toBe(90);
    expect(resolved.hf_weight_gain_24h_kg).toBe(1.0);
  });

  it('uses 88% SpO2 critical threshold by default for COPD patients', () => {
    const resolved = resolvePlanThresholds(null, new Set(['COPD']));
    expect(resolved.spo2_critical_low).toBe(88);
  });

  it('overrides gender hydration target when Doctor sets fluid_limit_liters', () => {
    expect(resolveHydrationTarget(null, 'Female')).toEqual({
      hydration_target_liters: 2.2,
      is_fluid_restricted: false,
    });
    expect(resolveHydrationTarget({ fluid_limit_liters: 1.5 }, 'Male')).toEqual({
      hydration_target_liters: 1.5,
      is_fluid_restricted: true,
    });
  });

  it('clamps pagination limit between 1 and 100', () => {
    expect(parsePagination({ page: '2', limit: '500' })).toEqual({
      page: 2,
      limit: 100,
      offset: 100,
    });
    expect(formatPaginated(['a'], 150, 1, 100)).toEqual({
      data: ['a'],
      meta: { page: 1, limit: 100, total: 150, has_next: true },
    });
  });

  it('resolves local dates and converts local time to UTC cleanly', () => {
    const utc = localDateTimeToUtc('2026-12-20', '08:00', 'Africa/Cairo');
    expect(utc.toISOString()).toBe('2026-12-20T06:00:00.000Z');
    expect(getLocalDateString(utc, 'Africa/Cairo')).toBe('2026-12-20');
  });
});
