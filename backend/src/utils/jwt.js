const jwt = require('jsonwebtoken');
const { env } = require('../config/env');

function signAccessToken({ userId, tokenVersion }, options = {}) {
  if (!env.jwtSecret) {
    throw new Error('JWT_SECRET is not configured.');
  }
  return jwt.sign(
    {
      sub: String(userId),
      tokenVersion,
    },
    env.jwtSecret,
    {
      expiresIn: options.expiresIn || env.jwtExpiresIn,
    }
  );
}

function verifyAccessToken(token) {
  if (!env.jwtSecret) {
    throw new Error('JWT_SECRET is not configured.');
  }
  return jwt.verify(token, env.jwtSecret);
}

module.exports = {
  signAccessToken,
  verifyAccessToken,
};
