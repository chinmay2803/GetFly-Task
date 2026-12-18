const dotenv = require('dotenv');

dotenv.config({ quiet: true });

const nodeEnv = process.env.NODE_ENV || 'development';
const isTest = nodeEnv === 'test';
const isProduction = nodeEnv === 'production';

function parsePositiveInt(value, fallback) {
  const parsed = Number.parseInt(value, 10);
  return Number.isFinite(parsed) && parsed > 0 ? parsed : fallback;
}

const jwtSecret =
  process.env.JWT_SECRET ||
  (isTest ? 'test-only-jwt-secret-key-do-not-use-in-production' : '');

const env = {
  nodeEnv,
  isTest,
  isProduction,
  port: parsePositiveInt(process.env.PORT, 5000),
  mongodbUri: process.env.MONGODB_URI || '',
  jwtSecret,
  jwtExpiresIn: process.env.JWT_EXPIRES_IN || '7d',
  bcryptSaltRounds: parsePositiveInt(
    process.env.BCRYPT_SALT_ROUNDS,
    isTest ? 4 : 12
  ),
  corsOrigin: process.env.CORS_ORIGIN || '*',
  authRateLimitWindowMs: parsePositiveInt(
    process.env.AUTH_RATE_LIMIT_WINDOW_MS,
    15 * 60 * 1000
  ),
  authRateLimitMax: parsePositiveInt(process.env.AUTH_RATE_LIMIT_MAX, 20),
};

function validateRequiredEnv() {
  const missing = [];
  if (!env.mongodbUri) {
    missing.push('MONGODB_URI');
  }
  if (!env.jwtSecret || env.jwtSecret.length < 16) {
    missing.push('JWT_SECRET (minimum 16 characters)');
  }
  if (missing.length > 0) {
    throw new Error(
      `Missing or invalid required environment variables: ${missing.join(', ')}`
    );
  }
}

module.exports = {
  env,
  validateRequiredEnv,
};
