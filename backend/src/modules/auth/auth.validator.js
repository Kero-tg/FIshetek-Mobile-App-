import { z } from 'zod';

export const registerSchema = {
  body: z.object({
    full_name: z.string().trim().min(2).max(150),
    email: z.string().trim().email().max(255),
    password: z.string().min(8).max(128),
  }),
};

export const loginSchema = {
  body: z.object({
    email: z.string().trim().email().max(255),
    password: z.string().min(1).max(128),
  }),
};

export const googleAuthSchema = {
  body: z.object({
    id_token: z.string().trim().min(1),
  }),
};

export const refreshSchema = {
  body: z.object({
    refresh_token: z.string().trim().min(1),
  }),
};

export const forgotPasswordSchema = {
  body: z.object({
    email: z.string().trim().email().max(255),
  }),
};

export const resetPasswordSchema = {
  body: z.object({
    email: z.string().trim().email().max(255),
    code: z.string().trim().min(6).max(64),
    new_password: z.string().min(8).max(128),
  }),
};

export const verifyLoginOtpSchema = {
  body: z.object({
    email: z.string().trim().email().max(255),
    code: z.string().trim().regex(/^\d{6}$/, 'Verification code must be 6 digits'),
  }),
};
