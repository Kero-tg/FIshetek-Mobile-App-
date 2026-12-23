import { asyncHandler } from '../../utils/asyncHandler.js';
import { aiService } from './ai.service.js';

export function createAiController(service = aiService) {
  return {
    chat: asyncHandler(async (req, res) => {
      const result = await service.chat(req.user, req.validated.body.message);
      res.status(200).json(result);
    }),

    history: asyncHandler(async (req, res) => {
      const result = await service.getHistory(req.user.id, req.validated.query);
      res.status(200).json(result);
    }),
  };
}

export const aiController = createAiController();
