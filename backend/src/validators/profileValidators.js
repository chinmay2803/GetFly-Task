const { body } = require('express-validator');

const updateProfileRules = [
  body('name')
    .optional()
    .isString()
    .withMessage('Name must be a string')
    .trim()
    .notEmpty()
    .withMessage('Name cannot be empty')
    .isLength({ min: 2, max: 80 })
    .withMessage('Name must be between 2 and 80 characters'),

  body('email')
    .optional()
    .isString()
    .withMessage('Email must be a string')
    .trim()
    .toLowerCase()
    .isEmail()
    .withMessage('Please provide a valid email address')
    .isLength({ max: 254 })
    .withMessage('Email cannot exceed 254 characters'),

  body().custom((value) => {
    if (value.name === undefined && value.email === undefined) {
      throw new Error('Provide at least name or email to update');
    }
    return true;
  }),
];

const changePasswordRules = [
  body('currentPassword')
    .exists({ values: 'null' })
    .withMessage('Current password is required')
    .isString()
    .withMessage('Current password must be a string')
    .notEmpty()
    .withMessage('Current password cannot be empty'),

  body('newPassword')
    .exists({ values: 'null' })
    .withMessage('New password is required')
    .isString()
    .withMessage('New password must be a string')
    .isLength({ min: 8, max: 128 })
    .withMessage('New password must be between 8 and 128 characters')
    .custom((newPassword, { req }) => {
      if (newPassword === req.body.currentPassword) {
        throw new Error('New password must be different from current password');
      }
      return true;
    }),
];

module.exports = {
  updateProfileRules,
  changePasswordRules,
};
