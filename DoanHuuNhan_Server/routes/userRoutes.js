const express = require('express');
const router = express.Router();
const userController = require('../controllers/userController');

// GET /api/users - Get all users
router.get('/', userController.getAllUsers);

// PUT /api/users/:id - Update user role (admin only)
router.put('/:id', userController.updateUserRole);

// DELETE /api/users/:id - Delete user and their events
router.delete('/:id', userController.deleteUser);

module.exports = router;
