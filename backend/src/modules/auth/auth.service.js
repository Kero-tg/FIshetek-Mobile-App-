import crypto from 'node:crypto';
import bcrypt from 'bcryptjs';
import { OAuth2Client } from 'google-auth-library';
import jwt from 'jsonwebtoken';
import { env } from '../../config/env.js';
import { ROLES } from '../../constants/enums.js';
import { ERROR_CODES } from '../../constants/errorCodes.js';
import { withTransaction } from '../../db/transaction.js';
import { AppError } from '../../utils/appError.js';
import { buildInviteLink } from '../../utils/shareCode.js';
import { sendEmail } from '../notifications/emailAdapter.service.js';
import * as authRepo from './auth.repository.js';

const googleClient = new OAuth2Client(env.GOOGLE_CLIENT_ID || undefined);

function hashToken(rawToken) {
  return crypto.createHash('sha256').update(rawToken).digest('hex');
}

function generateSixDigitOtp() {
  return String(crypto.randomInt(100000, 1000000));
}

async function deliverOtpEmail(sendEmailFn, payload) {
  try {
    await sendEmailFn(payload);
  } catch (err) {
    console.error('SMTP email delivery error:', err?.message || err);
    throw new AppError(
      502,
      ERROR_CODES.INTERNAL_ERROR,
      'Failed to send verification email. Please verify SMTP settings.'
    );
  }
}

function sanitizeUser(user) {
  return {
    id: user.id,
    full_name: user.full_name,
    email: user.email,
    role: user.role,
    phone: user.phone ?? null,
    language: user.language || 'en',
    timezone: user.timezone || 'Africa/Cairo',
  };
}

function signAccessToken(user) {
  return jwt.sign(
    { sub: user.id, role: user.role },
    env.JWT_ACCESS_SECRET,
    { expiresIn: env.JWT_ACCESS_TTL }
  );
}

async function issueTokenPair(user, client, repo = authRepo) {
  const accessToken = signAccessToken(user);
  const rawRefreshToken = crypto.randomBytes(48).toString('hex');
  const expiresAt = new Date(Date.now() + env.JWT_REFRESH_TTL_DAYS * 24 * 60 * 60 * 1000);

  await repo.insertRefreshToken(
    {
      user_id: user.id,
      token_hash: hashToken(rawRefreshToken),
      expires_at: expiresAt,
    },
    client
  );

  return { access_token: accessToken, refresh_token: rawRefreshToken };
}

async function defaultVerifyGoogleIdToken(idToken) {
  if (!env.GOOGLE_CLIENT_ID) {
    throw new AppError(401, ERROR_CODES.UNAUTHORIZED, 'Google authentication is not configured');
  }
  const ticket = await googleClient.verifyIdToken({
    idToken,
    audience: env.GOOGLE_CLIENT_ID,
  });
  const payload = ticket.getPayload();
  if (!payload?.sub || !payload?.email) {
    throw new AppError(401, ERROR_CODES.UNAUTHORIZED, 'Invalid Google ID token');
  }
  return {
    googleId: payload.sub,
    email: payload.email,
    fullName: payload.name || payload.email.split('@')[0],
  };
}

export function createAuthService({
  repo = authRepo,
  runTransaction = withTransaction,
  verifyGoogleFn = defaultVerifyGoogleIdToken,
  sendEmailFn = sendEmail,
} = {}) {
  async function storeOtpInTransaction(user, client) {
    const otp = generateSixDigitOtp();
    const ttlSeconds = 600;
    const expiresAt = new Date(Date.now() + ttlSeconds * 1000);
    await repo.invalidatePendingLoginOtps(user.id, client);
    await repo.insertLoginOtp(
      {
        user_id: user.id,
        token_hash: hashToken(otp),
        expires_at: expiresAt,
      },
      client
    );
    return { otp, ttlSeconds };
  }

  async function verifyOtpAndIssueTokens({ email, code }) {
    const user = await repo.findUserByEmail(email);
    if (!user) {
      throw new AppError(401, ERROR_CODES.UNAUTHORIZED, 'Invalid or expired verification code');
    }

    const tokenHash = hashToken(code);
    return runTransaction(async (client) => {
      const otpRow = await repo.findValidLoginOtp(user.id, tokenHash, client);
      if (!otpRow) {
        throw new AppError(401, ERROR_CODES.UNAUTHORIZED, 'Invalid or expired verification code');
      }
      await repo.markLoginOtpUsed(otpRow.id, client);
      const verifiedUser =
        !user.email_verified_at && typeof repo.markEmailVerified === 'function'
          ? (await repo.markEmailVerified(user.id, client)) || user
          : user;
      const tokens = await issueTokenPair(verifiedUser, client, repo);
      return { user: sanitizeUser(verifiedUser), ...tokens };
    });
  }

  return {
    async register({ full_name, email, password }) {
      const existing = await repo.findUserByEmail(email);
      if (existing && (existing.email_verified_at || existing.google_id)) {
        throw new AppError(409, ERROR_CODES.EMAIL_EXISTS, 'Email is already registered');
      }

      const passwordHash = await bcrypt.hash(password, 10);
      const { user, otp, ttlSeconds } = await runTransaction(async (client) => {
        const targetUser =
          existing && typeof repo.updatePendingUnverifiedUser === 'function'
            ? await repo.updatePendingUnverifiedUser(
                { userId: existing.id, full_name, password_hash: passwordHash },
                client
              )
            : await repo.createUser(
                { email, password_hash: passwordHash, full_name, email_verified_at: null },
                client
              );
        if (!targetUser) {
          throw new AppError(409, ERROR_CODES.EMAIL_EXISTS, 'Email is already registered');
        }
        const issued = await storeOtpInTransaction(targetUser, client);
        return { user: targetUser, ...issued };
      });

      await deliverOtpEmail(sendEmailFn, {
        to: user.email,
        subject: 'FiS7etk Email Verification Code',
        text: `Your FiS7etk account verification code is: ${otp}\nThis code expires in 10 minutes.`,
      });

      return {
        otp_required: true,
        email: user.email,
        expires_in_seconds: ttlSeconds,
        message: 'Verification code sent to your email.',
      };
    },

    async verifyRegisterOtp(payload) {
      return verifyOtpAndIssueTokens(payload);
    },

    async login({ email, password }) {
      const user = await repo.findUserByEmail(email);
      if (!user || !user.password_hash) {
        throw new AppError(401, ERROR_CODES.UNAUTHORIZED, 'Invalid email or password');
      }

      const matches = await bcrypt.compare(password, user.password_hash);
      if (!matches) {
        throw new AppError(401, ERROR_CODES.UNAUTHORIZED, 'Invalid email or password');
      }

      const { otp, ttlSeconds } = await runTransaction((client) =>
        storeOtpInTransaction(user, client)
      );

      await deliverOtpEmail(sendEmailFn, {
        to: user.email,
        subject: 'FiS7etk Login Verification Code',
        text: `Your FiS7etk login verification code is: ${otp}\nThis code expires in 10 minutes.`,
      });

      return {
        otp_required: true,
        email: user.email,
        expires_in_seconds: ttlSeconds,
        message: 'Verification code sent to your email.',
      };
    },

    async verifyLoginOtp(payload) {
      return verifyOtpAndIssueTokens(payload);
    },

    async googleLogin({ id_token }) {
      let profile;
      try {
        profile = await verifyGoogleFn(id_token);
      } catch (err) {
        if (err instanceof AppError) throw err;
        throw new AppError(401, ERROR_CODES.UNAUTHORIZED, 'Invalid Google ID token');
      }

      return runTransaction(async (client) => {
        let user = await repo.findUserByGoogleOrEmail(profile.googleId, profile.email, client);
        if (!user) {
          user = await repo.createUser(
            {
              email: profile.email,
              google_id: profile.googleId,
              full_name: profile.fullName,
              email_verified_at: new Date(),
            },
            client
          );
        } else if (!user.google_id) {
          user = await repo.attachGoogleId(user.id, profile.googleId, client);
        } else if (!user.email_verified_at && typeof repo.markEmailVerified === 'function') {
          user = (await repo.markEmailVerified(user.id, client)) || user;
        }

        const tokens = await issueTokenPair(user, client, repo);
        return { user: sanitizeUser(user), ...tokens };
      });
    },

    async refresh({ refresh_token }) {
      const tokenHash = hashToken(refresh_token);
      return runTransaction(async (client) => {
        const existing = await repo.findActiveRefreshToken(tokenHash, client);
        if (!existing) {
          throw new AppError(401, ERROR_CODES.UNAUTHORIZED, 'Invalid or expired refresh token');
        }
        await repo.revokeRefreshTokenByHash(tokenHash, client);
        const user = { id: existing.user_id, role: existing.role };
        return issueTokenPair(user, client, repo);
      });
    },

    async logout({ refresh_token }) {
      await repo.revokeRefreshTokenByHash(hashToken(refresh_token));
      return { success: true };
    },

    async forgotPassword({ email }) {
      const user = await repo.findUserByEmail(email);
      if (!user) {
        throw new AppError(404, ERROR_CODES.NOT_FOUND, 'No account found with this email');
      }

      const otp = generateSixDigitOtp();
      const expiresAt = new Date(Date.now() + 15 * 60 * 1000);
      await repo.insertPasswordResetToken({
        user_id: user.id,
        token_hash: hashToken(otp),
        expires_at: expiresAt,
      });

      await deliverOtpEmail(sendEmailFn, {
        to: user.email,
        subject: 'FiS7etk Password Reset Code',
        text: `Your FiS7etk password reset code is: ${otp}\nThis code expires in 15 minutes.`,
      });

      return { message: 'Password reset code sent.' };
    },

    async resetPassword({ email, code, new_password }) {
      const user = await repo.findUserByEmail(email);
      if (!user) {
        throw new AppError(404, ERROR_CODES.NOT_FOUND, 'Account not found');
      }

      const tokenHash = hashToken(code);
      return runTransaction(async (client) => {
        const resetRow = await repo.findValidPasswordResetToken(user.id, tokenHash, client);
        if (!resetRow) {
          throw new AppError(400, ERROR_CODES.BAD_REQUEST, 'Invalid or expired reset code');
        }
        const passwordHash = await bcrypt.hash(new_password, 10);
        await repo.updateUserPassword(user.id, passwordHash, client);
        await repo.markPasswordResetTokenUsed(resetRow.id, client);
        await repo.revokeAllUserRefreshTokens(user.id, client);
        return { success: true };
      });
    },

    async getMe(userId) {
      const summary = await repo.getAuthMeSummary(userId);
      if (!summary) {
        throw new AppError(404, ERROR_CODES.NOT_FOUND, 'User not found');
      }

      let profileComplete = false;
      if (summary.role === ROLES.PATIENT) profileComplete = Boolean(summary.has_patient_profile);
      if (summary.role === ROLES.CAREGIVER) profileComplete = Boolean(summary.has_caregiver_profile);
      if (summary.role === ROLES.DOCTOR) profileComplete = Boolean(summary.has_doctor_profile);

      const conditions = Array.isArray(summary.conditions) ? summary.conditions : [];
      return {
        user: sanitizeUser(summary),
        role: summary.role,
        profile_complete: profileComplete,
        conditions_complete: summary.role === ROLES.PATIENT ? conditions.length > 0 : profileComplete,
        conditions,
        diabetes_type: summary.diabetes_type ?? null,
        share_code: summary.share_code ?? null,
        invite_link: summary.share_code ? buildInviteLink(summary.share_code) : null,
        unread_count: summary.unread_count ?? 0,
      };
    },
  };
}

export const authService = createAuthService();
