const DISCLAIMERS = Object.freeze({
  en: 'Summaries and patterns based on your recorded data only. This is not medical advice or a diagnosis.',
  ar: 'ملخصات وأنماط مبنية على بياناتك المسجلة فقط. هذا ليس تشخيصاً طبياً ولا بديلاً عن استشارة الطبيب.',
});

const PROHIBITED_PATTERNS = [
  /\b(you have|you are diagnosed with|diagnosis is|diagnose you)\b/i,
  /\b(increase your dose|decrease your dose|change your dose|adjust your dose|stop taking|start taking|prescribe|take \d+\s*(mg|units|ml))\b/i,
  /(تزود الجرعة|زود الجرعة|قلل الجرعة|غير الجرعة|وقف الدواء|وقف الدوا|أنت مصاب ب|التشخيص هو)/i,
];

export function detectLanguage(text, fallback = 'en') {
  if (/[\u0600-\u06FF]/.test(text || '')) return 'ar';
  return fallback === 'ar' ? 'ar' : 'en';
}

export function getLocalizedDisclaimer(language = 'en') {
  return language === 'ar' ? DISCLAIMERS.ar : DISCLAIMERS.en;
}

export function buildNonDiagnosticSystemPrompt(context, language = 'en') {
  const replyLang = language === 'ar' ? 'Arabic' : 'English';
  return [
    'You are the FiS7etk Health Assistant.',
    'STRICT SAFETY RULES:',
    '1. ONLY explain and summarize patterns from the recorded patient data provided below.',
    '2. NEVER diagnose any disease or medical condition.',
    '3. NEVER prescribe medications, recommend starting/stopping a medication, or suggest changing any medication dose.',
    '4. If asked for a diagnosis, dose adjustment, or emergency instructions, politely decline and advise contacting their doctor or local emergency services.',
    `5. Reply clearly in ${replyLang}.`,
    '',
    'RECORDED PATIENT DATA CONTEXT:',
    JSON.stringify({
      conditions: context.conditions,
      diabetes_type: context.profile?.diabetes_type,
      vitals_30d: context.vitalsSummary,
      adherence_14d_percent: context.adherencePercent,
      recent_alerts: context.recentAlerts,
      recent_symptoms: context.recentSymptoms,
    }),
  ].join('\n');
}

export function buildSafeDataSummaryFallback(context, language = 'en') {
  const glucose = context.vitalsSummary?.find((v) => v.vital_type === 'glucose');
  const adherence = context.adherencePercent ?? 100;

  if (language === 'ar') {
    const glucoseText = glucose
      ? `خلال آخر 30 يوماً سجلت ${glucose.count} قراءة سكر بمتوسط ${glucose.avg_val} mg/dL (أقل قيمة ${glucose.min_val} وأعلى قيمة ${glucose.max_val}).`
      : 'لا توجد قراءات سكر مسجلة خلال آخر 30 يوماً.';
    return `${glucoseText} نسبة الالتزام بالأدوية خلال آخر 14 يوماً هي ${adherence}%. لا يمكنني تقديم تشخيص طبي أو اقتراح تعديل للجرعات؛ يُرجى مراجعة طبيبك المعالج لأي قرار طبي.`;
  }

  const glucoseText = glucose
    ? `Over the past 30 days, you logged ${glucose.count} glucose reading(s) with an average of ${glucose.avg_val} mg/dL (range ${glucose.min_val}–${glucose.max_val} mg/dL).`
    : 'No glucose readings were recorded in the past 30 days.';
  return `${glucoseText} Your 14-day medication adherence is ${adherence}%. I cannot diagnose conditions or advise changing medication doses—please consult your doctor for medical guidance.`;
}

/**
 * Verifies LLM output does not contain diagnostic or prescribing statements.
 * Replaces unsafe output with a deterministic recorded-data summary.
 */
export function sanitizeAssistantReply(rawReply, context, language = 'en') {
  const text = (rawReply || '').trim();
  if (!text) {
    return {
      reply: buildSafeDataSummaryFallback(context, language),
      blockedUnsafe: true,
    };
  }

  const isUnsafe = PROHIBITED_PATTERNS.some((rx) => rx.test(text));
  if (isUnsafe) {
    return {
      reply: buildSafeDataSummaryFallback(context, language),
      blockedUnsafe: true,
    };
  }

  return { reply: text, blockedUnsafe: false };
}
