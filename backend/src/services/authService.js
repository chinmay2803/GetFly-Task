const bcrypt = require('bcrypt');
const User = require('../models/User');
const { env } = require('../config/env');
const ApiError = require('../utils/ApiError');
const { signAccessToken } = require('../utils/jwt');

function normalizeEmail(email) {
  return String(email).trim().toLowerCase();
}

async function registerUser({ name, email, password }) {
  const normalizedEmail = normalizeEmail(email);

  const existing = await User.findOne({ email: normalizedEmail });
  if (existing) {
    throw new ApiError(409, 'Email is already registered');
  }

  const passwordHash = await bcrypt.hash(password, env.bcryptSaltRounds);

  const user = await User.create({
    name: name.trim(),
    email: normalizedEmail,
    passwordHash,
    tokenVersion: 0,
  });

  const token = signAccessToken({
    userId: user.id,
    tokenVersion: user.tokenVersion,
  });

  return {
    token,
    user: user.toJSON(),
  };
}

async function loginUser({ email, password }) {
  const normalizedEmail = normalizeEmail(email);

  const user = await User.findOne({ email: normalizedEmail }).select('+passwordHash');
  if (!user) {
    throw new ApiError(401, 'Invalid email or password');
  }

  const isPasswordValid = await bcrypt.compare(password, user.passwordHash);
  if (!isPasswordValid) {
    throw new ApiError(401, 'Invalid email or password');
  }

  const token = signAccessToken({
    userId: user.id,
    tokenVersion: user.tokenVersion,
  });

  return {
    token,
    user: user.toJSON(),
  };
}

async function logoutUser(userId) {
  await User.findByIdAndUpdate(userId, { $inc: { tokenVersion: 1 } });
}

module.exports = {
  registerUser,
  loginUser,
  logoutUser,
};
