import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import { env } from './config/env.js';
import { ERROR_CODES } from './constants/errorCodes.js';
import { errorHandler } from './middleware/errorHandler.js';
import { requestLogger } from './middleware/requestLogger.js';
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
app.use(requestLogger);

app.get('/health', (_req, res) => {
  res.status(200).json({ status: 'ok', service: 'fis7etk-backend' });
});

app.use('/api/v1', apiRouter);

app.use((req, _res, next) => {
  next(new AppError(404, ERROR_CODES.NOT_FOUND, `Route ${req.method} ${req.originalUrl} not found`));
});

app.use(errorHandler);

export default app;
