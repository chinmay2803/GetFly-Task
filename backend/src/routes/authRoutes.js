const express = require('express');
const authController = require('../controllers/authController');
const { requireAuth } = require('../middleware/auth');
const { validateRequest } = require('../middleware/validate');
const { authRateLimiter } = require('../middleware/rateLimiter');
const { registerRules, loginRules } = require('../validators/authValidators');

const router = express.Router();

router.post('/register', authRateLimiter, registerRules, validateRequest, authController.register);
router.post('/login', authRateLimiter, loginRules, validateRequest, authController.login);
router.get('/me', requireAuth, authController.me);
router.post('/logout', requireAuth, authController.logout);

module.exports = router;
