const express = require('express');
const taskController = require('../controllers/taskController');
const { requireAuth } = require('../middleware/auth');
const { validateRequest } = require('../middleware/validate');
const {
  taskIdParamRules,
  createTaskRules,
  updateTaskRules,
  listTasksQueryRules,
} = require('../validators/taskValidators');

const router = express.Router();

router.use(requireAuth);

// Keep static /summary before parameter /:id route.
router.get('/summary', taskController.getTaskSummary);
router.post('/', createTaskRules, validateRequest, taskController.createTask);
router.get('/', listTasksQueryRules, validateRequest, taskController.listTasks);
router.get('/:id', taskIdParamRules, validateRequest, taskController.getTaskById);
router.put('/:id', updateTaskRules, validateRequest, taskController.updateTask);
router.patch('/:id/complete', taskIdParamRules, validateRequest, taskController.completeTask);
router.patch('/:id/reopen', taskIdParamRules, validateRequest, taskController.reopenTask);
router.delete('/:id', taskIdParamRules, validateRequest, taskController.deleteTask);

module.exports = router;
