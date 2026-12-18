const express = require('express');
const profileController = require('../controllers/profileController');
const { requireAuth } = require('../middleware/auth');
const { validateRequest } = require('../middleware/validate');
const {
  updateProfileRules,
  changePasswordRules,
} = require('../validators/profileValidators');

const router = express.Router();

router.use(requireAuth);

router.get('/', profileController.getProfile);
router.put('/', updateProfileRules, validateRequest, profileController.updateProfile);
router.patch(
  '/password',
  changePasswordRules,
  validateRequest,
  profileController.changePassword
);

module.exports = router;
