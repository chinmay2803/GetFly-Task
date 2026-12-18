const mongoose = require('mongoose');
const { Task } = require('../models/Task');
const ApiError = require('../utils/ApiError');

const UPCOMING_WINDOW_MS = 7 * 24 * 60 * 60 * 1000;

function escapeRegex(value) {
  return value.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

function buildTaskFilter(userId, query = {}) {
  const now = new Date();
  const sevenDaysFromNow = new Date(now.getTime() + UPCOMING_WINDOW_MS);

  const filter = {
    userId: new mongoose.Types.ObjectId(userId),
  };

  if (query.priority) {
    filter.priority = query.priority;
  }

  if (query.status && query.status !== 'all') {
    switch (query.status) {
      case 'pending':
        filter.isCompleted = false;
        break;
      case 'completed':
        filter.isCompleted = true;
        break;
      case 'overdue':
        filter.isCompleted = false;
        filter.dueDate = { $lt: now };
        break;
      case 'upcoming':
        filter.isCompleted = false;
        filter.dueDate = { $gte: now, $lte: sevenDaysFromNow };
        break;
      default:
        break;
    }
  } else if (query.isCompleted === 'true' || query.isCompleted === true) {
    filter.isCompleted = true;
  } else if (query.isCompleted === 'false' || query.isCompleted === false) {
    filter.isCompleted = false;
  }

  if (query.search && query.search.trim().length > 0) {
    const safePattern = new RegExp(escapeRegex(query.search.trim()), 'i');
    filter.$or = [{ title: safePattern }, { description: safePattern }];
  }

  return filter;
}

async function createTask(userId, payload) {
  const task = await Task.create({
    userId,
    title: payload.title,
    description: payload.description ?? '',
    priority: payload.priority ?? 'Medium',
    dueDate: payload.dueDate,
    isCompleted: false,
    completedAt: null,
  });

  return task.toJSON();
}

async function listTasks(userId, query = {}) {
  const page = Number.isInteger(query.page) && query.page > 0 ? query.page : 1;
  const limit =
    Number.isInteger(query.limit) && query.limit > 0 ? Math.min(query.limit, 100) : 20;
  const skip = (page - 1) * limit;

  const sortBy = query.sortBy || 'dueDate';
  const sortOrder = query.sortOrder === 'desc' ? -1 : 1;
  const filter = buildTaskFilter(userId, query);

  let tasks;
  let total;

  if (sortBy === 'priority') {
    const [totalCount, aggregated] = await Promise.all([
      Task.countDocuments(filter),
      Task.aggregate([
        { $match: filter },
        {
          $addFields: {
            priorityRank: {
              $switch: {
                branches: [
                  { case: { $eq: ['$priority', 'High'] }, then: 3 },
                  { case: { $eq: ['$priority', 'Medium'] }, then: 2 },
                ],
                default: 1,
              },
            },
          },
        },
        { $sort: { priorityRank: sortOrder, dueDate: 1, _id: 1 } },
        { $skip: skip },
        { $limit: limit },
      ]),
    ]);

    total = totalCount;
    tasks = aggregated.map((doc) => Task.hydrate(doc).toJSON());
  } else {
    const sortSpec = { [sortBy]: sortOrder };
    if (sortBy !== 'dueDate') {
      sortSpec.dueDate = 1;
    }
    sortSpec._id = 1;

    const [totalCount, docs] = await Promise.all([
      Task.countDocuments(filter),
      Task.find(filter).sort(sortSpec).skip(skip).limit(limit),
    ]);

    total = totalCount;
    tasks = docs.map((doc) => doc.toJSON());
  }

  const totalPages = total === 0 ? 0 : Math.ceil(total / limit);

  return {
    tasks,
    pagination: {
      page,
      limit,
      total,
      totalPages,
      hasNextPage: page < totalPages,
      hasPrevPage: page > 1 && totalPages > 0,
    },
  };
}

async function getTaskById(userId, taskId) {
  const task = await Task.findOne({ _id: taskId, userId });
  if (!task) {
    throw new ApiError(404, 'Task not found');
  }
  return task.toJSON();
}

async function updateTask(userId, taskId, payload) {
  const updates = {};

  if (payload.title !== undefined) {
    updates.title = payload.title;
  }
  if (payload.description !== undefined) {
    updates.description = payload.description ?? '';
  }
  if (payload.priority !== undefined) {
    updates.priority = payload.priority;
  }
  if (payload.dueDate !== undefined) {
    updates.dueDate = payload.dueDate;
  }
  if (payload.isCompleted !== undefined) {
    updates.isCompleted = payload.isCompleted;
    updates.completedAt = payload.isCompleted ? new Date() : null;
  }

  const task = await Task.findOneAndUpdate(
    { _id: taskId, userId },
    { $set: updates },
    { returnDocument: 'after', runValidators: true }
  );

  if (!task) {
    throw new ApiError(404, 'Task not found');
  }

  return task.toJSON();
}

async function completeTask(userId, taskId) {
  const task = await Task.findOne({ _id: taskId, userId });
  if (!task) {
    throw new ApiError(404, 'Task not found');
  }

  if (!task.isCompleted) {
    task.isCompleted = true;
    task.completedAt = new Date();
    await task.save();
  }

  return task.toJSON();
}

async function reopenTask(userId, taskId) {
  const task = await Task.findOneAndUpdate(
    { _id: taskId, userId },
    { $set: { isCompleted: false, completedAt: null } },
    { returnDocument: 'after' }
  );

  if (!task) {
    throw new ApiError(404, 'Task not found');
  }

  return task.toJSON();
}

async function deleteTask(userId, taskId) {
  const task = await Task.findOneAndDelete({ _id: taskId, userId });
  if (!task) {
    throw new ApiError(404, 'Task not found');
  }
  return task.toJSON();
}

async function getTaskSummary(userId) {
  const ownerId = new mongoose.Types.ObjectId(userId);
  const now = new Date();
  const sevenDaysFromNow = new Date(now.getTime() + UPCOMING_WINDOW_MS);

  const [total, pending, completed, overdue, upcoming, overdueTasks, upcomingTasks] =
    await Promise.all([
      Task.countDocuments({ userId: ownerId }),
      Task.countDocuments({ userId: ownerId, isCompleted: false }),
      Task.countDocuments({ userId: ownerId, isCompleted: true }),
      Task.countDocuments({
        userId: ownerId,
        isCompleted: false,
        dueDate: { $lt: now },
      }),
      Task.countDocuments({
        userId: ownerId,
        isCompleted: false,
        dueDate: { $gte: now, $lte: sevenDaysFromNow },
      }),
      Task.find({
        userId: ownerId,
        isCompleted: false,
        dueDate: { $lt: now },
      })
        .sort({ dueDate: 1 })
        .limit(5),
      Task.find({
        userId: ownerId,
        isCompleted: false,
        dueDate: { $gte: now, $lte: sevenDaysFromNow },
      })
        .sort({ dueDate: 1 })
        .limit(5),
    ]);

  return {
    counts: {
      total,
      pending,
      completed,
      overdue,
      upcoming,
    },
    overdueTasks: overdueTasks.map((doc) => doc.toJSON()),
    upcomingTasks: upcomingTasks.map((doc) => doc.toJSON()),
    generatedAt: now.toISOString(),
  };
}

module.exports = {
  createTask,
  listTasks,
  getTaskById,
  updateTask,
  completeTask,
  reopenTask,
  deleteTask,
  getTaskSummary,
};
