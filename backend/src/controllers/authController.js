const { matchedData } = require('express-validator');
const asyncHandler = require('../utils/asyncHandler');
const { sendSuccess } = require('../utils/apiResponse');
const authService = require('../services/authService');

const register = asyncHandler(async (req, res) => {
  const { name, email, password } = matchedData(req, { locations: ['body'] });
  const result = await authService.registerUser({ name, email, password });

  return sendSuccess(res, {
    statusCode: 201,
    message: 'Account created successfully',
    data: result,
  });
});

const login = asyncHandler(async (req, res) => {
  const { email, password } = matchedData(req, { locations: ['body'] });
  const result = await authService.loginUser({ email, password });

  return sendSuccess(res, {
    statusCode: 200,
    message: 'Logged in successfully',
    data: result,
  });
});

const me = asyncHandler(async (req, res) => {
  return sendSuccess(res, {
    statusCode: 200,
    message: 'Authenticated user retrieved',
    data: {
      user: req.user.toJSON(),
    },
  });
});

const logout = asyncHandler(async (req, res) => {
  await authService.logoutUser(req.userId);
  return sendSuccess(res, {
    statusCode: 200,
    message: 'Logged out successfully',
  });
});

module.exports = {
  register,
  login,
  me,
  logout,
};
