const mongoose = require('mongoose');
const User = require('../models/User');
const ApiError = require('../utils/ApiError');
const asyncHandler = require('../utils/asyncHandler');
const { verifyAccessToken } = require('../utils/jwt');

const requireAuth = asyncHandler(async (req, _res, next) => {
  const authHeader = req.headers.authorization;
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    throw new ApiError(401, 'Authentication required');
  }

  const token = authHeader.slice(7).trim();
  if (!token) {
    throw new ApiError(401, 'Authentication required');
  }

  let payload;
  try {
    payload = verifyAccessToken(token);
  } catch (err) {
    if (err.name === 'TokenExpiredError') {
      throw new ApiError(401, 'Session expired. Please log in again.');
    }
    throw new ApiError(401, 'Invalid authentication token');
  }

  if (!payload || !payload.sub || !mongoose.isValidObjectId(payload.sub)) {
    throw new ApiError(401, 'Invalid authentication token');
  }

  const user = await User.findById(payload.sub);
  if (!user) {
    throw new ApiError(401, 'Invalid authentication token');
  }

  if (
    typeof payload.tokenVersion !== 'number' ||
    user.tokenVersion !== payload.tokenVersion
  ) {
    throw new ApiError(401, 'Session has been invalidated. Please log in again.');
  }

  // Strictly bind authenticated user identity from verified JWT only.
  req.user = user;
  req.userId = user._id;
  next();
});

module.exports = {
  requireAuth,
};
