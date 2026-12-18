const { body, param, query } = require('express-validator');
const { TASK_PRIORITIES } = require('../models/Task');

const VALID_STATUS_FILTERS = ['all', 'pending', 'completed', 'overdue', 'upcoming'];
const VALID_SORT_FIELDS = ['dueDate', 'createdAt', 'updatedAt', 'priority', 'title'];
const VALID_SORT_ORDERS = ['asc', 'desc'];

const taskIdParamRules = [
  param('id').isMongoId().withMessage('Invalid task ID'),
];

const createTaskRules = [
  body('title')
    .exists({ values: 'null' })
    .withMessage('Task title is required')
    .isString()
    .withMessage('Task title must be a string')
    .trim()
    .notEmpty()
    .withMessage('Task title cannot be empty')
    .isLength({ min: 1, max: 120 })
    .withMessage('Task title cannot exceed 120 characters'),

  body('description')
    .optional({ values: 'null' })
    .isString()
    .withMessage('Description must be a string')
    .trim()
    .isLength({ max: 2000 })
    .withMessage('Description cannot exceed 2000 characters'),

  body('priority')
    .optional({ values: 'null' })
    .isString()
    .withMessage('Priority must be a string')
    .isIn(TASK_PRIORITIES)
    .withMessage('Priority must be Low, Medium, or High'),

  body('dueDate')
    .exists({ values: 'null' })
    .withMessage('Due date is required')
    .isISO8601()
    .withMessage('Due date must be a valid ISO 8601 date-time string')
    .toDate(),
];

const updateTaskRules = [
  ...taskIdParamRules,
  body('title')
    .optional()
    .isString()
    .withMessage('Task title must be a string')
    .trim()
    .notEmpty()
    .withMessage('Task title cannot be empty')
    .isLength({ min: 1, max: 120 })
    .withMessage('Task title cannot exceed 120 characters'),

  body('description')
    .optional({ values: 'null' })
    .isString()
    .withMessage('Description must be a string')
    .trim()
    .isLength({ max: 2000 })
    .withMessage('Description cannot exceed 2000 characters'),

  body('priority')
    .optional()
    .isString()
    .withMessage('Priority must be a string')
    .isIn(TASK_PRIORITIES)
    .withMessage('Priority must be Low, Medium, or High'),

  body('dueDate')
    .optional()
    .isISO8601()
    .withMessage('Due date must be a valid ISO 8601 date-time string')
    .toDate(),

  body('isCompleted')
    .optional()
    .isBoolean({ strict: true })
    .withMessage('isCompleted must be a boolean'),

  body().custom((value) => {
    const allowed = ['title', 'description', 'priority', 'dueDate', 'isCompleted'];
    const hasUpdateField = allowed.some((key) => value[key] !== undefined);
    if (!hasUpdateField) {
      throw new Error('At least one task field must be provided for update');
    }
    return true;
  }),
];

const listTasksQueryRules = [
  query('search')
    .optional()
    .isString()
    .withMessage('Search query must be a string')
    .trim()
    .isLength({ max: 120 })
    .withMessage('Search query cannot exceed 120 characters'),

  query('status')
    .optional()
    .isIn(VALID_STATUS_FILTERS)
    .withMessage(`Status filter must be one of: ${VALID_STATUS_FILTERS.join(', ')}`),

  query('isCompleted')
    .optional()
    .isIn(['true', 'false'])
    .withMessage('isCompleted must be true or false'),

  query('priority')
    .optional()
    .isIn(TASK_PRIORITIES)
    .withMessage('Priority must be Low, Medium, or High'),

  query('sortBy')
    .optional()
    .isIn(VALID_SORT_FIELDS)
    .withMessage(`sortBy must be one of: ${VALID_SORT_FIELDS.join(', ')}`),

  query('sortOrder')
    .optional()
    .isIn(VALID_SORT_ORDERS)
    .withMessage('sortOrder must be asc or desc'),

  query('page')
    .optional()
    .isInt({ min: 1, max: 10000 })
    .withMessage('Page must be a positive integer')
    .toInt(),

  query('limit')
    .optional()
    .isInt({ min: 1, max: 100 })
    .withMessage('Limit must be an integer between 1 and 100')
    .toInt(),
];

module.exports = {
  taskIdParamRules,
  createTaskRules,
  updateTaskRules,
  listTasksQueryRules,
};
