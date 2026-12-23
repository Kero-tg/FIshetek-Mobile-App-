import app from './app.js';
import { env } from './config/env.js';
import { checkDatabaseConnection, closePool } from './db/pool.js';
import { startCronJobs, stopCronJobs } from './jobs/index.js';

async function bootstrap() {
  try {
    await checkDatabaseConnection();
    console.info('PostgreSQL connection verified.');
  } catch (err) {
    console.error('PostgreSQL startup check failed:', err.message);
  }

  const server = app.listen(env.PORT, () => {
    console.info(`FiS7etk backend listening on port ${env.PORT} (${env.NODE_ENV})`);
  });

  startCronJobs();

  async function shutdown(signal) {
    console.info(`Received ${signal}, shutting down gracefully...`);
    stopCronJobs();
    server.close(async () => {
      await closePool();
      process.exit(0);
    });
  }

  process.on('SIGTERM', () => shutdown('SIGTERM'));
  process.on('SIGINT', () => shutdown('SIGINT'));
}

bootstrap();
