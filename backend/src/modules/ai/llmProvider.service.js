import { GoogleGenAI } from '@google/genai';
import { env } from '../../config/env.js';
import { buildContextualAssistantReply } from './aiSafety.service.js';

let cachedGeminiClient = null;
let cachedGeminiKey = null;

function getGeminiClient() {
  if (!cachedGeminiClient || cachedGeminiKey !== env.LLM_API_KEY) {
    cachedGeminiClient = new GoogleGenAI({ apiKey: env.LLM_API_KEY });
    cachedGeminiKey = env.LLM_API_KEY;
  }
  return cachedGeminiClient;
}

function formatInteractionInput(messages) {
  if (!messages || messages.length === 0) return '';
  if (messages.length === 1) return messages[0].content || '';
  const history = messages
    .slice(0, -1)
    .map((m) => `${m.sender === 'assistant' ? 'Assistant' : 'Patient'}: ${m.content}`)
    .join('\n');
  const latest = messages[messages.length - 1]?.content || '';
  return `Recent conversation:\n${history}\n\nCurrent patient message:\n${latest}`;
}

/**
 * Pluggable LLM adapter supporting 'mock' (deterministic summary from context), 'gemini' (@google/genai Interactions + generateContent), and 'openai'.
 */
export async function generateLlmResponse({ systemPrompt, messages, context, language }) {
  const lastUserMessage = messages[messages.length - 1]?.content || '';
  if (env.LLM_PROVIDER === 'mock' || !env.LLM_API_KEY) {
    return buildContextualAssistantReply(context, language, lastUserMessage);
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

  // Gemini via official @google/genai SDK (Interactions API primary, generateContent fallback)
  const ai = getGeminiClient();
  const model = env.LLM_MODEL || 'gemini-2.5-flash';

  try {
    const interaction = await ai.interactions.create({
      model,
      input: formatInteractionInput(messages),
      system_instruction: systemPrompt,
      generation_config: {
        temperature: 0.2,
        max_output_tokens: 500,
      },
    });
    if (interaction?.output_text) {
      return interaction.output_text;
    }
  } catch {
    // Fallback to standard generateContent for models/projects where Interactions API is unavailable
  }

  const response = await ai.models.generateContent({
    model,
    contents: messages.map((m) => ({
      role: m.sender === 'assistant' ? 'model' : 'user',
      parts: [{ text: m.content }],
    })),
    config: {
      systemInstruction: systemPrompt,
      temperature: 0.2,
      maxOutputTokens: 500,
    },
  });
  return response?.text || '';
}
