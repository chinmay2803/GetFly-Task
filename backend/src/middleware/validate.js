const { validationResult } = require('express-validator');
const ApiError = require('../utils/ApiError');

function validateRequest(req, _res, next) {
  const result = validationResult(req);
  if (result.isEmpty()) {
    return next();
  }

  const errors = result.array({ onlyFirstError: true }).map((err) => ({
    field: err.path || err.param || 'body',
    message: err.msg,
  }));

  return next(new ApiError(400, errors[0]?.message || 'Validation failed', errors));
}

module.exports = {
  validateRequest,
};
