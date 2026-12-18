const bcrypt = require('bcrypt');
const User = require('../models/User');
const { env } = require('../config/env');
const ApiError = require('../utils/ApiError');

async function getProfile(userId) {
  const user = await User.findById(userId);
  if (!user) {
    throw new ApiError(404, 'User not found');
  }
  return user.toJSON();
}

async function updateProfile(userId, { name, email }) {
  const updates = {};

  if (name !== undefined) {
    updates.name = name.trim();
  }

  if (email !== undefined) {
    const normalizedEmail = email.trim().toLowerCase();
    const existing = await User.findOne({
      email: normalizedEmail,
      _id: { $ne: userId },
    });
    if (existing) {
      throw new ApiError(409, 'Email is already in use by another account');
    }
    updates.email = normalizedEmail;
  }

  const user = await User.findByIdAndUpdate(
    userId,
    { $set: updates },
    { returnDocument: 'after', runValidators: true }
  );

  if (!user) {
    throw new ApiError(404, 'User not found');
  }

  return user.toJSON();
}

async function changePassword(userId, { currentPassword, newPassword }) {
  const user = await User.findById(userId).select('+passwordHash');
  if (!user) {
    throw new ApiError(404, 'User not found');
  }

  const isCurrentValid = await bcrypt.compare(currentPassword, user.passwordHash);
  if (!isCurrentValid) {
    throw new ApiError(400, 'Current password is incorrect');
  }

  user.passwordHash = await bcrypt.hash(newPassword, env.bcryptSaltRounds);
  user.tokenVersion += 1;
  await user.save();

  return {
    message: 'Password updated successfully. Please log in again.',
  };
}

module.exports = {
  getProfile,
  updateProfile,
  changePassword,
};
