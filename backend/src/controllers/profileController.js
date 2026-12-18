const { matchedData } = require('express-validator');
const asyncHandler = require('../utils/asyncHandler');
const { sendSuccess } = require('../utils/apiResponse');
const profileService = require('../services/profileService');

const getProfile = asyncHandler(async (req, res) => {
  const user = await profileService.getProfile(req.userId);

  return sendSuccess(res, {
    statusCode: 200,
    message: 'Profile retrieved successfully',
    data: { user },
  });
});

const updateProfile = asyncHandler(async (req, res) => {
  const { name, email } = matchedData(req, { locations: ['body'], includeOptionals: false });
  const user = await profileService.updateProfile(req.userId, { name, email });

  return sendSuccess(res, {
    statusCode: 200,
    message: 'Profile updated successfully',
    data: { user },
  });
});

const changePassword = asyncHandler(async (req, res) => {
  const { currentPassword, newPassword } = matchedData(req, { locations: ['body'] });
  const result = await profileService.changePassword(req.userId, {
    currentPassword,
    newPassword,
  });

  return sendSuccess(res, {
    statusCode: 200,
    message: result.message,
  });
});

module.exports = {
  getProfile,
  updateProfile,
  changePassword,
};
