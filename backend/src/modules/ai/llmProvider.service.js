import { env } from '../../config/env.js';
import { buildSafeDataSummaryFallback } from './aiSafety.service.js';

/**
 * Pluggable LLM adapter supporting 'mock' (deterministic summary from context), 'gemini', and 'openai'.
 */
export async function generateLlmResponse({ systemPrompt, messages, context, language }) {
  if (env.LLM_PROVIDER === 'mock' || !env.LLM_API_KEY) {
    const lastUserMessage = messages[messages.length - 1]?.content || '';
    const wantsUnsafeTest = /diagnose|dose/i.test(lastUserMessage);
    const summary = buildSafeDataSummaryFallback(context, language);
    if (wantsUnsafeTest) {
      return language === 'ar'
        ? `بناءً على بياناتك المسجلة فقط: ${summary}`
        : `Based on your recorded data only: ${summary}`;
    }
    return summary;
  }

  if (env.LLM_PROVIDER === 'openai') {
    const response = await fetch('https://api.openai.com/v1/chat/completions', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${env.LLM_API_KEY}`,
      },
      body: JSON.stringify({
        model: env.LLM_MODEL || 'gpt-4o-mini',
        temperature: 0.2,
        messages: [
          { role: 'system', content: systemPrompt },
          ...messages.map((m) => ({
            role: m.sender === 'assistant' ? 'assistant' : 'user',
            content: m.content,
          })),
        ],
      }),
    });
    if (!response.ok) {
      throw new Error(`OpenAI provider error: ${response.status}`);
    }
    const data = await response.json();
    return data.choices?.[0]?.message?.content || '';
  }

  // Gemini REST API
  const model = env.LLM_MODEL || 'gemini-2.5-flash';
  const url = `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(model)}:generateContent?key=${encodeURIComponent(env.LLM_API_KEY)}`;
  const response = await fetch(url, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      systemInstruction: { parts: [{ text: systemPrompt }] },
      contents: messages.map((m) => ({
        role: m.sender === 'assistant' ? 'model' : 'user',
        parts: [{ text: m.content }],
      })),
      generationConfig: { temperature: 0.2, maxOutputTokens: 500 },
    }),
  });
  if (!response.ok) {
    throw new Error(`Gemini provider error: ${response.status}`);
  }
  const data = await response.json();
  return data.candidates?.[0]?.content?.parts?.[0]?.text || '';
}
