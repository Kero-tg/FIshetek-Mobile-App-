import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import { env } from './config/env.js';
import { ERROR_CODES } from './constants/errorCodes.js';
import { AppError } from './utils/appError.js';
import apiRouter from './routes.js';

const app = express();

app.use(helmet());
app.use(
  cors({
    origin: env.CORS_ORIGIN === '*' ? true : env.CORS_ORIGIN.split(','),
    credentials: true,
  })
);
app.use(express.json({ limit: '1mb' }));

app.get('/health', (_req, res) => {
  res.status(200).json({ status: 'ok', service: 'fis7etk-backend' });
});

app.use('/api/v1', apiRouter);

app.use((req, _res, next) => {
  next(new AppError(404, ERROR_CODES.NOT_FOUND, `Route ${req.method} ${req.originalUrl} not found`));
});

// Replaced by src/middleware/errorHandler.js in BE-003
app.use((err, _req, res, _next) => {
  const status = err.statusCode || 500;
  res.status(status).json({
    error: {
      code: err.code || ERROR_CODES.INTERNAL_ERROR,
      message: status >= 500 && env.NODE_ENV === 'production'
        ? 'Internal server error'
        : err.message || 'Internal server error',
      details: err.details || [],
    },
  });
});

export default app;
