const express = require('express');
const router = express.Router();
const eventController = require('../controllers/eventController');

// GET /api/events/search - Search events by keyword (must be before '/')
router.get('/search', eventController.searchEvents);

// GET /api/events - Get events with filtering
router.get('/', eventController.getAllEvents);

// POST /api/events - Create new event
router.post('/', eventController.createEvent);

// PUT /api/events/:id - Update event with role-based authorization
router.put('/:id', eventController.updateEvent);

// DELETE /api/events/:id - Delete event with role-based authorization
router.delete('/:id', eventController.deleteEvent);

module.exports = router;
