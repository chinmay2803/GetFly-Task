const mongoose = require('mongoose');
const { env } = require('../config/env');
const ApiError = require('../utils/ApiError');

function notFoundHandler(req, _res, next) {
  next(new ApiError(404, `Route not found: ${req.method} ${req.originalUrl}`));
}

function errorHandler(err, _req, res, _next) {
  let statusCode = err.statusCode || 500;
  let message = err.message || 'Internal server error';
  let errors = err.errors || undefined;

  if (err instanceof SyntaxError && err.status === 400 && 'body' in err) {
    statusCode = 400;
    message = 'Malformed JSON request body';
  } else if (err instanceof mongoose.Error.CastError) {
    statusCode = 400;
    message = `Invalid ${err.path || 'identifier'} format`;
  } else if (err instanceof mongoose.Error.ValidationError) {
    statusCode = 400;
    errors = Object.values(err.errors).map((e) => ({
      field: e.path,
      message: e.message,
    }));
    message = errors[0]?.message || 'Validation failed';
  } else if (err && err.code === 11000) {
    statusCode = 409;
    const duplicateField = err.keyPattern ? Object.keys(err.keyPattern)[0] : 'field';
    message =
      duplicateField === 'email'
        ? 'Email is already registered'
        : `Duplicate value for ${duplicateField}`;
  } else if (statusCode >= 500 && env.isProduction) {
    message = 'Internal server error';
    errors = undefined;
  }

  const payload = {
    success: false,
    message,
  };

  if (errors && errors.length > 0) {
    payload.errors = errors;
  }

  if (!env.isProduction && statusCode >= 500 && err.stack && !env.isTest) {
    console.error(err);
  }

  return res.status(statusCode).json(payload);
}

module.exports = {
  notFoundHandler,
  errorHandler,
};
