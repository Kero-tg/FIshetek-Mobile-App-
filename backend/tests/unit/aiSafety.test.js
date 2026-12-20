import { describe, expect, it } from 'vitest';
import {
  buildNonDiagnosticSystemPrompt,
  detectLanguage,
  getLocalizedDisclaimer,
  sanitizeAssistantReply,
} from '../../src/modules/ai/aiSafety.service.js';

describe('AI Safety Guardrails (Rule 7)', () => {
  const sampleContext = {
    conditions: ['Diabetes'],
    profile: { diabetes_type: 'Type 2' },
    vitalsSummary: [{ vital_type: 'glucose', count: 5, avg_val: 118, min_val: 96, max_val: 142 }],
    adherencePercent: 90,
    recentAlerts: [],
    recentSymptoms: [],
  };

  it('intercepts diagnostic or dosage advice in English and Arabic and returns safe summary', () => {
    const enBlocked = sanitizeAssistantReply(
      'You have uncontrolled diabetes, so increase your dose to 1000 mg tomorrow.',
      sampleContext,
      'en'
    );
    expect(enBlocked.blockedUnsafe).toBe(true);
    expect(enBlocked.reply).toContain('118 mg/dL');
    expect(enBlocked.reply).toContain('90%');

    const arBlocked = sanitizeAssistantReply(
      'بناءً على الأرقام أنصحك أن تزود الجرعة وتوقف الدواء القديم.',
      sampleContext,
      'ar'
    );
    expect(arBlocked.blockedUnsafe).toBe(true);
    expect(arBlocked.reply).toContain('118 mg/dL');
    expect(getLocalizedDisclaimer('ar')).toContain('ليس تشخيصاً');
  });

  it('allows safe recorded-data summaries and builds non-diagnostic system prompt', () => {
    const safe = sanitizeAssistantReply(
      'Your 30-day average glucose was 118 mg/dL across 5 readings.',
      sampleContext,
      'en'
    );
    expect(safe.blockedUnsafe).toBe(false);
    expect(detectLanguage('لخص أسبوعي')).toBe('ar');

    const prompt = buildNonDiagnosticSystemPrompt(sampleContext, 'en');
    expect(prompt).toContain('NEVER diagnose');
    expect(prompt).toContain('NEVER prescribe');
  });
});
