import { ERROR_CODES } from '../../constants/errorCodes.js';
import { AppError } from '../../utils/appError.js';
import { formatPaginated, parsePagination } from '../../utils/pagination.js';
import * as medsRepo from '../medications/medications.repository.js';
import * as aiRepo from './ai.repository.js';
import {
  buildNonDiagnosticSystemPrompt,
  detectLanguage,
  getLocalizedDisclaimer,
  sanitizeAssistantReply,
} from './aiSafety.service.js';
import { generateLlmResponse } from './llmProvider.service.js';

export function createAiService({
  repo = aiRepo,
  medsRepository = medsRepo,
  llmFn = generateLlmResponse,
} = {}) {
  return {
    async chat(user, message) {
      const ctx = await repo.getPatientAiContext(user.id);
      if (!ctx) {
        throw new AppError(400, ERROR_CODES.BAD_REQUEST, 'Complete patient profile before using AI Assistant');
      }

      const adherencePercent = await medsRepository.calculateAdherencePercent(user.id, 14);
      const enrichedContext = { ...ctx, adherencePercent };
      const language = detectLanguage(message, user.language || ctx.profile?.language || 'en');
      const systemPrompt = buildNonDiagnosticSystemPrompt(enrichedContext, language);

      await repo.insertAiMessage({ patient_id: user.id, sender: 'user', content: message });

      const messages = [
        ...(ctx.recentHistory || []),
        { sender: 'user', content: message },
      ];

      let rawReply = '';
      try {
        rawReply = await llmFn({
          systemPrompt,
          messages,
          context: enrichedContext,
          language,
        });
      } catch (err) {
        console.warn('[AI] LLM provider failed, using contextual fallback:', err?.message || err);
        rawReply = '';
      }

      const { reply } = sanitizeAssistantReply(rawReply, enrichedContext, language, message);
      await repo.insertAiMessage({ patient_id: user.id, sender: 'assistant', content: reply });

      return {
        reply,
        disclaimer: getLocalizedDisclaimer(language),
      };
    },

    async getHistory(userId, query) {
      const { page, limit, offset } = parsePagination(query);
      const { rows, total } = await repo.listAiHistory(userId, { limit, offset });
      return formatPaginated(rows, total, page, limit);
    },
  };
}

export const aiService = createAiService();
