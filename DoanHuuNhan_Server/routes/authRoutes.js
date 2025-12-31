const express = require('express');
const router = express.Router();
const authController = require('../controllers/authController');

// POST /api/register - Create user
router.post('/register', authController.register);

// POST /api/login - Login user
router.post('/login', authController.login);

module.exports = router;
