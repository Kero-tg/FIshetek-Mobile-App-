import { asyncHandler } from '../../utils/asyncHandler.js';
import { authService } from './auth.service.js';

export function createAuthController(service = authService) {
  return {
    register: asyncHandler(async (req, res) => {
      const result = await service.register(req.validated.body);
      res.status(201).json(result);
    }),

    verifyRegisterOtp: asyncHandler(async (req, res) => {
      const result = await service.verifyRegisterOtp(req.validated.body);
      res.status(200).json(result);
    }),

    login: asyncHandler(async (req, res) => {
      const result = await service.login(req.validated.body);
      res.status(200).json(result);
    }),

    verifyLoginOtp: asyncHandler(async (req, res) => {
      const result = await service.verifyLoginOtp(req.validated.body);
      res.status(200).json(result);
    }),

    google: asyncHandler(async (req, res) => {
      const result = await service.googleLogin(req.validated.body);
      res.status(200).json(result);
    }),

    refresh: asyncHandler(async (req, res) => {
      const result = await service.refresh(req.validated.body);
      res.status(200).json(result);
    }),

    logout: asyncHandler(async (req, res) => {
      const result = await service.logout(req.validated.body);
      res.status(200).json(result);
    }),

    forgotPassword: asyncHandler(async (req, res) => {
      const result = await service.forgotPassword(req.validated.body);
      res.status(200).json(result);
    }),

    resetPassword: asyncHandler(async (req, res) => {
      const result = await service.resetPassword(req.validated.body);
      res.status(200).json(result);
    }),

    me: asyncHandler(async (req, res) => {
      const result = await service.getMe(req.user.id);
      res.status(200).json(result);
    }),
  };
}

export const authController = createAuthController();
