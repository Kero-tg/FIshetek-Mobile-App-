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
      recent_vitals: context.recentVitals,
      active_medications: context.activeMeds,
      adherence_14d_percent: context.adherencePercent,
      latest_checkin: context.latestCheckin,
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

const VITAL_UNITS = Object.freeze({
  glucose: 'mg/dL',
  bp: 'mmHg',
  weight: 'kg',
  spo2: '%',
  pef: 'L/min',
  pulse: 'bpm',
  resp_rate: 'breaths/min',
});

function formatRecentVitalValue(vital) {
  if (!vital) return null;
  const unit = vital.unit || VITAL_UNITS[vital.vital_type] || '';
  if (vital.vital_type === 'bp' && vital.value_secondary !== null && vital.value_secondary !== undefined) {
    return `${vital.value_primary}/${vital.value_secondary} ${unit}`.trim();
  }
  return `${vital.value_primary} ${unit}`.trim();
}

/**
 * Generates a topic-aware, non-diagnostic reply from the patient's recorded data
 * when the external LLM provider is unavailable or configured in mock mode.
 */
export function buildContextualAssistantReply(context, language = 'en', userMessage = '') {
  const msg = (userMessage || '').trim();
  const isAr = language === 'ar';
  const name = context.profile?.full_name || '';
  const conditions = Array.isArray(context.conditions) ? context.conditions : [];
  const vitalsSummary = Array.isArray(context.vitalsSummary) ? context.vitalsSummary : [];
  const recentVitals = Array.isArray(context.recentVitals) ? context.recentVitals : [];
  const activeMeds = Array.isArray(context.activeMeds) ? context.activeMeds : [];
  const recentAlerts = Array.isArray(context.recentAlerts) ? context.recentAlerts : [];
  const recentSymptoms = Array.isArray(context.recentSymptoms) ? context.recentSymptoms : [];
  const adherence = context.adherencePercent ?? 100;

  const glucoseSummary = vitalsSummary.find((v) => v.vital_type === 'glucose');
  const bpSummary = vitalsSummary.find((v) => v.vital_type === 'bp');
  const weightSummary = vitalsSummary.find((v) => v.vital_type === 'weight');
  const latestGlucose = recentVitals.find((v) => v.vital_type === 'glucose');
  const latestBp = recentVitals.find((v) => v.vital_type === 'bp');
  const latestWeight = recentVitals.find((v) => v.vital_type === 'weight');

  const asksUnsafe = /(diagnos|prescrib|dose|dosage|medication change|stop taking|emergency|chest pain|تشخيص|مرض ايه|جرعة|جرعه|تعديل الدواء|وقف الدواء|طوارئ|ألم في الصدر)/i.test(msg);
  if (asksUnsafe) {
    const safePrefix = isAr
      ? 'لا يمكنني تقديم تشخيص طبي أو تعديل جرعات الأدوية. إذا كنت تشعر بأعراض طارئة يُرجى التواصل مع طبيبك أو الطوارئ فوراً.'
      : 'I cannot provide a medical diagnosis or recommend changing medication doses. If you are experiencing urgent symptoms, please contact your doctor or local emergency services right away.';
    const extra = glucoseSummary
      ? (isAr
          ? ` أحدث ملخص مسجل: متوسط السكر ${glucoseSummary.avg_val} mg/dL والالتزام بالأدوية ${adherence}%.`
          : ` Latest recorded summary: average glucose ${glucoseSummary.avg_val} mg/dL and ${adherence}% medication adherence.`)
      : '';
    return `${safePrefix}${extra}`;
  }

  const isGreeting = /^(hi|hello|hey|good morning|good evening|thanks|thank you|ok|اهلا|أهلا|مرحبا|السلام عليكم|ازيك|إزيك|عامل ايه|عامل إيه|صباح الخير|مساء الخير|شكرا|شكراً|تمام)[!.؟?،,\s]*$/i.test(msg);
  if (isGreeting) {
    const helloName = name ? ` ${name}` : '';
    if (isAr) {
      return `أهلاً بك${helloName}! أنا مساعدك الصحي في FiS7etk. يمكنك سؤالي عن قراءات السكر أو الضغط، التزامك بالأدوية، الأعراض، أو ملخص حالتك خلال آخر 30 يوماً.`;
    }
    return `Hello${helloName}! I'm your FiS7etk Health Assistant. You can ask me about your glucose or blood pressure trends, medication adherence, recent symptoms, alerts, or a summary of your logged progress.`;
  }

  const sections = [];
  const wantsGlucose = /(glucose|sugar|blood sugar|fasting|post.?meal|tir|سكر|السكر|صائم|فاطر|قراءات السكر)/i.test(msg);
  const wantsBp = /(bp|blood pressure|pressure|pulse|heart|ضغط|الضغط|نبض)/i.test(msg);
  const wantsMeds = /(med|medication|pill|adherence|taken|missed|دواء|الدواء|ادوية|أدوية|أدويتي|التزام|الالتزام)/i.test(msg);
  const wantsWeight = /(weight|bmi|meal|food|diet|exercise|activity|walk|وزن|الوزن|اكل|أكل|وجبة|رياضة|مشي|نشاط)/i.test(msg);
  const wantsAlerts = /(alert|warning|symptom|feeling|pain|dizzy|tired|تنبيه|تنبيهات|تحذير|أعراض|اعراض|تعب|دوخة|حاسس)/i.test(msg);

  if (wantsGlucose) {
    if (glucoseSummary) {
      const latestText = latestGlucose
        ? (isAr ? ` وآخر قراءة مسجلة ${formatRecentVitalValue(latestGlucose)}.` : ` Latest logged reading: ${formatRecentVitalValue(latestGlucose)}.`)
        : '';
      sections.push(
        isAr
          ? `خلال آخر 30 يوماً سجلت ${glucoseSummary.count} قراءة سكر بمتوسط ${glucoseSummary.avg_val} mg/dL (بين ${glucoseSummary.min_val} و${glucoseSummary.max_val} mg/dL).${latestText}`
          : `Over the past 30 days, you logged ${glucoseSummary.count} glucose reading(s) averaging ${glucoseSummary.avg_val} mg/dL (range ${glucoseSummary.min_val}–${glucoseSummary.max_val} mg/dL).${latestText}`
      );
    } else {
      sections.push(
        isAr
          ? 'لا توجد قراءات سكر مسجلة خلال آخر 30 يوماً حتى الآن. يمكنك تسجيل قراءة جديدة من شاشة متابعة السكر لعرض المتوسط والاتجاهات.'
          : 'You have no glucose readings logged in the past 30 days yet. Log a reading in the glucose tracker to start seeing your trends.'
      );
    }
  }

  if (wantsBp) {
    if (bpSummary) {
      const latestText = latestBp
        ? (isAr ? ` وآخر قياس ${formatRecentVitalValue(latestBp)}.` : ` Most recent: ${formatRecentVitalValue(latestBp)}.`)
        : '';
      sections.push(
        isAr
          ? `خلال آخر 30 يوماً سجلت ${bpSummary.count} قياس ضغط دم بمتوسط انقباضي ${bpSummary.avg_val} mmHg.${latestText}`
          : `Over the past 30 days, you logged ${bpSummary.count} blood pressure reading(s) with an average systolic value of ${bpSummary.avg_val} mmHg.${latestText}`
      );
    } else {
      sections.push(
        isAr
          ? 'لم يتم تسجيل قراءات ضغط دم خلال آخر 30 يوماً.'
          : 'No blood pressure readings were recorded in the past 30 days.'
      );
    }
  }

  if (wantsMeds) {
    const medNames = activeMeds.map((m) => (m.dose ? `${m.name} (${m.dose})` : m.name)).join('، ');
    if (isAr) {
      const medsPart = medNames ? ` الأدوية النشطة المسجلة: ${medNames}.` : '';
      sections.push(`نسبة التزامك بالأدوية خلال آخر 14 يوماً هي ${adherence}%.${medsPart}`);
    } else {
      const medsPart = medNames ? ` Active medications: ${activeMeds.map((m) => (m.dose ? `${m.name} (${m.dose})` : m.name)).join(', ')}.` : '';
      sections.push(`Your 14-day medication adherence is ${adherence}%.${medsPart}`);
    }
  }

  if (wantsWeight) {
    if (weightSummary || latestWeight) {
      const wText = latestWeight ? formatRecentVitalValue(latestWeight) : `${weightSummary.avg_val} kg`;
      sections.push(
        isAr
          ? `أحدث/متوسط الوزن المسجل هو ${wText}. يمكنك متابعة الوجبات والنشاط البدني من قسم Lifestyle لمتابعة تقدمك مع طبيبك.`
          : `Your recorded weight is ${wText}. You can continue logging meals and physical activity in the Lifestyle tracker to share progress with your doctor.`
      );
    } else {
      sections.push(
        isAr
          ? 'لا توجد قراءات وزن مسجلة مؤخراً. يمكنك تسجيل الوزن والوجبات والنشاط البدني يومياً من شاشات المتابعة لمتابعة نمط حياتك.'
          : 'No recent weight entries are logged. You can track weight, meals, and daily activity in the Lifestyle section to spot patterns over time.'
      );
    }
  }

  if (wantsAlerts) {
    if (recentAlerts.length > 0 || recentSymptoms.length > 0) {
      const alertPart = recentAlerts.length > 0
        ? (isAr
            ? `يوجد ${recentAlerts.length} تنبيه(ات) خلال آخر 14 يوماً، أحدثها: "${recentAlerts[0].title}" (${recentAlerts[0].severity}).`
            : `You have ${recentAlerts.length} alert(s) in the last 14 days, most recently "${recentAlerts[0].title}" (${recentAlerts[0].severity}).`)
        : '';
      const symPart = recentSymptoms.length > 0
        ? (isAr
            ? ` كما سجلت ${recentSymptoms.length} سجل أعراض (أحدث شدة: ${recentSymptoms[0].severity}).`
            : ` You also logged ${recentSymptoms.length} symptom entry(s) (latest severity: ${recentSymptoms[0].severity}).`)
        : '';
      sections.push(`${alertPart}${symPart}`.trim());
    } else {
      sections.push(
        isAr
          ? 'لا توجد تنبيهات أو أعراض مسجلة خلال آخر 14 يوماً.'
          : 'There are no alerts or symptom entries recorded in the past 14 days.'
      );
    }
  }

  if (sections.length > 0) {
    return sections.join(' ');
  }

  // General summary tailored to whatever data exists for this patient
  const summaryParts = [];
  if (conditions.length > 0) {
    summaryParts.push(
      isAr ? `الحالات المتابعة: ${conditions.join('، ')}.` : `Tracked conditions: ${conditions.join(', ')}.`
    );
  }
  if (glucoseSummary) {
    summaryParts.push(
      isAr
        ? `متوسط السكر (30 يوم): ${glucoseSummary.avg_val} mg/dL (${glucoseSummary.count} قراءات).`
        : `30-day average glucose: ${glucoseSummary.avg_val} mg/dL (${glucoseSummary.count} readings).`
    );
  }
  if (bpSummary) {
    summaryParts.push(
      isAr
        ? `متوسط الضغط الانقباضي: ${bpSummary.avg_val} mmHg (${bpSummary.count} قياسات).`
        : `Average systolic BP: ${bpSummary.avg_val} mmHg (${bpSummary.count} readings).`
    );
  }
  summaryParts.push(
    isAr
      ? `الالتزام بالأدوية (14 يوم): ${adherence}%.`
      : `14-day medication adherence: ${adherence}%.`
  );
  if (context.latestCheckin?.feeling) {
    summaryParts.push(
      isAr
        ? `آخر فحص يومي: ${context.latestCheckin.feeling}.`
        : `Latest daily check-in: ${context.latestCheckin.feeling}.`
    );
  }
  if (recentAlerts.length > 0) {
    summaryParts.push(
      isAr
        ? `التنبيهات الأخيرة: ${recentAlerts.length}.`
        : `Recent alerts: ${recentAlerts.length}.`
    );
  }
  if (summaryParts.length <= 1 && !glucoseSummary && !bpSummary) {
    return isAr
      ? `نسبة الالتزام بالأدوية المسجلة ${adherence}%، ولم تسجل قراءات حيوية خلال آخر 30 يوماً بعد. اسألني عن السكر، الضغط، الأدوية، أو التنبيهات وسأعرض لك التفاصيل المتاحة.`
      : `Your recorded medication adherence is ${adherence}%, and no vital readings are logged for the past 30 days yet. Ask about glucose, blood pressure, medications, symptoms, or alerts anytime.`;
  }

  return summaryParts.join(' ');
}

/**
 * Verifies LLM output does not contain diagnostic or prescribing statements.
 * Replaces unsafe output with a deterministic recorded-data summary.
 */
export function sanitizeAssistantReply(rawReply, context, language = 'en', userMessage = '') {
  const text = (rawReply || '').trim();
  if (!text) {
    return {
      reply: userMessage
        ? buildContextualAssistantReply(context, language, userMessage)
        : buildSafeDataSummaryFallback(context, language),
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
