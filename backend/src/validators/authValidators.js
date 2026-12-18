const { body } = require('express-validator');

const registerRules = [
  body('name')
    .exists({ values: 'null' })
    .withMessage('Name is required')
    .isString()
    .withMessage('Name must be a string')
    .trim()
    .notEmpty()
    .withMessage('Name cannot be empty')
    .isLength({ min: 2, max: 80 })
    .withMessage('Name must be between 2 and 80 characters'),

  body('email')
    .exists({ values: 'null' })
    .withMessage('Email is required')
    .isString()
    .withMessage('Email must be a string')
    .trim()
    .toLowerCase()
    .isEmail()
    .withMessage('Please provide a valid email address')
    .isLength({ max: 254 })
    .withMessage('Email cannot exceed 254 characters'),

  body('password')
    .exists({ values: 'null' })
    .withMessage('Password is required')
    .isString()
    .withMessage('Password must be a string')
    .isLength({ min: 8, max: 128 })
    .withMessage('Password must be between 8 and 128 characters'),
];

const loginRules = [
  body('email')
    .exists({ values: 'null' })
    .withMessage('Email is required')
    .isString()
    .withMessage('Email must be a string')
    .trim()
    .toLowerCase()
    .isEmail()
    .withMessage('Please provide a valid email address'),

  body('password')
    .exists({ values: 'null' })
    .withMessage('Password is required')
    .isString()
    .withMessage('Password must be a string')
    .notEmpty()
    .withMessage('Password cannot be empty'),
];

module.exports = {
  registerRules,
  loginRules,
};
