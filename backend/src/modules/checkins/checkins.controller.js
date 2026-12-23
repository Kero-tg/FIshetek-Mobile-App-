import { asyncHandler } from '../../utils/asyncHandler.js';
import { checkinsService } from './checkins.service.js';

export function createCheckinsController(service = checkinsService) {
  return {
    questions: asyncHandler(async (req, res) => {
      const result = await service.getQuestions(req.user);
      res.status(200).json(result);
    }),

    list: asyncHandler(async (req, res) => {
      const result = await service.listCheckins(req.user, req.validated.query);
      res.status(200).json(result);
    }),

    submit: asyncHandler(async (req, res) => {
      const result = await service.submitCheckin(req.user, req.validated.body);
      res.status(201).json(result);
    }),
  };
}

export const checkinsController = createCheckinsController();
