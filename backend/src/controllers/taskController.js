const { matchedData } = require('express-validator');
const asyncHandler = require('../utils/asyncHandler');
const { sendSuccess } = require('../utils/apiResponse');
const taskService = require('../services/taskService');

const createTask = asyncHandler(async (req, res) => {
  const data = matchedData(req, { locations: ['body'], includeOptionals: false });
  const task = await taskService.createTask(req.userId, data);

  return sendSuccess(res, {
    statusCode: 201,
    message: 'Task created successfully',
    data: { task },
  });
});

const listTasks = asyncHandler(async (req, res) => {
  const query = matchedData(req, { locations: ['query'], includeOptionals: false });
  const result = await taskService.listTasks(req.userId, query);

  return sendSuccess(res, {
    statusCode: 200,
    message: 'Tasks retrieved successfully',
    data: result,
  });
});

const getTaskSummary = asyncHandler(async (req, res) => {
  const summary = await taskService.getTaskSummary(req.userId);

  return sendSuccess(res, {
    statusCode: 200,
    message: 'Task summary retrieved successfully',
    data: summary,
  });
});

const getTaskById = asyncHandler(async (req, res) => {
  const task = await taskService.getTaskById(req.userId, req.params.id);

  return sendSuccess(res, {
    statusCode: 200,
    message: 'Task retrieved successfully',
    data: { task },
  });
});

const updateTask = asyncHandler(async (req, res) => {
  const data = matchedData(req, { locations: ['body'], includeOptionals: false });
  const task = await taskService.updateTask(req.userId, req.params.id, data);

  return sendSuccess(res, {
    statusCode: 200,
    message: 'Task updated successfully',
    data: { task },
  });
});

const completeTask = asyncHandler(async (req, res) => {
  const task = await taskService.completeTask(req.userId, req.params.id);

  return sendSuccess(res, {
    statusCode: 200,
    message: 'Task marked as completed',
    data: { task },
  });
});

const reopenTask = asyncHandler(async (req, res) => {
  const task = await taskService.reopenTask(req.userId, req.params.id);

  return sendSuccess(res, {
    statusCode: 200,
    message: 'Task reopened successfully',
    data: { task },
  });
});

const deleteTask = asyncHandler(async (req, res) => {
  await taskService.deleteTask(req.userId, req.params.id);

  return sendSuccess(res, {
    statusCode: 200,
    message: 'Task deleted successfully',
  });
});

module.exports = {
  createTask,
  listTasks,
  getTaskSummary,
  getTaskById,
  updateTask,
  completeTask,
  reopenTask,
  deleteTask,
};
