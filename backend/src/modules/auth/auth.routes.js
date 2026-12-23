import { Router } from 'express';
import { authGuard } from '../../middleware/authGuard.js';
import { authRateLimiter } from '../../middleware/rateLimiter.js';
import { validate } from '../../middleware/validate.js';
import { authController } from './auth.controller.js';
import {
  forgotPasswordSchema,
  googleAuthSchema,
  loginSchema,
  refreshSchema,
  registerSchema,
  resetPasswordSchema,
  verifyLoginOtpSchema,
} from './auth.validator.js';

const router = Router();

router.post('/register', authRateLimiter, validate(registerSchema), authController.register);
router.post('/register/verify-otp', authRateLimiter, validate(verifyLoginOtpSchema), authController.verifyRegisterOtp);
router.post('/login', authRateLimiter, validate(loginSchema), authController.login);
router.post('/login/verify-otp', authRateLimiter, validate(verifyLoginOtpSchema), authController.verifyLoginOtp);
router.post('/google', authRateLimiter, validate(googleAuthSchema), authController.google);
router.post('/refresh', authRateLimiter, validate(refreshSchema), authController.refresh);
router.post('/logout', authGuard, validate(refreshSchema), authController.logout);
router.post('/forgot-password', authRateLimiter, validate(forgotPasswordSchema), authController.forgotPassword);
router.post('/reset-password', authRateLimiter, validate(resetPasswordSchema), authController.resetPassword);
router.get('/me', authGuard, authController.me);

export default router;
