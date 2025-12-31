const Event = require('../models/Event');

// GET /api/events - Get events with filtering
exports.getAllEvents = async (req, res) => {
  try {
    const { role, currentUserId, targetUserId } = req.query;

    let query = {};

    // Filter events based on role
    if (role === 'user') {
      // Regular users: only see their own visible events
      query = {
        createdBy: currentUserId,
        isVisible: true
      };
    } else if (role === 'admin' || role === 'manager') {
      // Admin/Manager: 
      // - If targetUserId provided: show that user's events
      // - If not provided: show their own calendar
      const userIdToFilter = targetUserId || currentUserId;
      query = { createdBy: userIdToFilter };
    } else {
      // Default: only visible events for current user
      query = {
        createdBy: currentUserId,
        isVisible: true
      };
    }

    const events = await Event.find(query)
      .populate('categoryId')
      .populate('createdBy', '-password');

    res.json(events);
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Error fetching events',
      error: error.message
    });
  }
};

// POST /api/events - Create new event
exports.createEvent = async (req, res) => {
  try {
    const { title, description, startTime, endTime, categoryId, createdBy, type, isCompleted } = req.body;

    // Check for time conflicts
    const newStart = new Date(startTime);
    const newEnd = new Date(endTime);

    const conflictingEvent = await Event.findOne({
      createdBy: createdBy,
      $or: [
        {
          // New event starts during an existing event
          startTime: { $lte: newStart },
          endTime: { $gt: newStart }
        },
        {
          // New event ends during an existing event
          startTime: { $lt: newEnd },
          endTime: { $gte: newEnd }
        },
        {
          // New event completely contains an existing event
          startTime: { $gte: newStart },
          endTime: { $lte: newEnd }
        }
      ]
    });

    if (conflictingEvent) {
      return res.status(409).json({
        success: false,
        message: 'Bạn đã có lịch trong khoảng thời gian này!'
      });
    }

    const newEvent = new Event({
      title,
      description,
      startTime,
      endTime,
      categoryId,
      createdBy,
      type: type || 'event',
      isCompleted: isCompleted || false
    });

    await newEvent.save();

    const populatedEvent = await Event.findById(newEvent._id)
      .populate('categoryId')
      .populate('createdBy', '-password');

    res.status(201).json({
      success: true,
      message: 'Event created successfully',
      event: populatedEvent
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Error creating event',
      error: error.message
    });
  }
};

// DELETE /api/events/:id - Delete event with role-based authorization
exports.deleteEvent = async (req, res) => {
  try {
    const eventId = req.params.id;
    const { requestUserId, requestRole } = req.body;

    // Find the event
    const event = await Event.findById(eventId);

    if (!event) {
      return res.status(404).json({
        success: false,
        message: 'Event not found'
      });
    }

    // Check authorization
    const isAdmin = requestRole === 'admin';
    const isOwner = requestRole === 'user' && event.createdBy.toString() === requestUserId;

    if (!isAdmin && !isOwner) {
      return res.status(403).json({
        success: false,
        message: 'Not authorized to delete this event'
      });
    }

    // Delete the event
    await Event.findByIdAndDelete(eventId);

    res.json({
      success: true,
      message: 'Event deleted successfully'
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Error deleting event',
      error: error.message
    });
  }
};

// PUT /api/events/:id - Update event with role-based authorization
exports.updateEvent = async (req, res) => {
  try {
    const eventId = req.params.id;
    const { requestUserId, requestRole, title, description, startTime, endTime, isVisible, type, isCompleted } = req.body;

    // Find the event
    const event = await Event.findById(eventId);

    if (!event) {
      return res.status(404).json({
        success: false,
        message: 'Event not found'
      });
    }

    // Check authorization
    const isAdmin = requestRole === 'admin';
    const isOwner = event.createdBy.toString() === requestUserId;

    if (!isAdmin && !isOwner) {
      return res.status(403).json({
        success: false,
        message: 'Not authorized to update this event'
      });
    }

    // Check for time conflicts if start or end time is being updated
    if (startTime !== undefined || endTime !== undefined) {
      const newStart = new Date(startTime || event.startTime);
      const newEnd = new Date(endTime || event.endTime);

      const conflictingEvent = await Event.findOne({
        _id: { $ne: eventId }, // Exclude current event
        createdBy: event.createdBy,
        $or: [
          {
            // New time starts during an existing event
            startTime: { $lte: newStart },
            endTime: { $gt: newStart }
          },
          {
            // New time ends during an existing event
            startTime: { $lt: newEnd },
            endTime: { $gte: newEnd }
          },
          {
            // New time completely contains an existing event
            startTime: { $gte: newStart },
            endTime: { $lte: newEnd }
          }
        ]
      });

      if (conflictingEvent) {
        return res.status(409).json({
          success: false,
          message: 'Bạn đã có lịch trong khoảng thời gian này!'
        });
      }
    }

    // Update fields
    if (title !== undefined) event.title = title;
    if (description !== undefined) event.description = description;
    if (startTime !== undefined) event.startTime = startTime;
    if (endTime !== undefined) event.endTime = endTime;
    if (type !== undefined) event.type = type;
    if (isCompleted !== undefined) event.isCompleted = isCompleted;
    
    // Only admin can change visibility
    if (isAdmin && isVisible !== undefined) {
      event.isVisible = isVisible;
    }

    await event.save();

    const updatedEvent = await Event.findById(eventId)
      .populate('categoryId')
      .populate('createdBy', '-password');

    res.json({
      success: true,
      message: 'Event updated successfully',
      event: updatedEvent
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Error updating event',
      error: error.message
    });
  }
};

// GET /api/events/search - Search events by keyword
exports.searchEvents = async (req, res) => {
  try {
    const { q, userId, role } = req.query;

    if (!q) {
      return res.status(400).json({
        success: false,
        message: 'Search keyword (q) is required'
      });
    }

    // Build query based on role
    let query = {
      $or: [
        { title: { $regex: q, $options: 'i' } },
        { description: { $regex: q, $options: 'i' } }
      ]
    };

    // Filter by user for regular users
    if (role === 'user') {
      query.createdBy = userId;
      query.isVisible = true;
    } else if (role === 'manager') {
      query.createdBy = userId;
    } else if (role === 'admin') {
      // Admin can search all events - no additional filter
    } else {
      // Default: only user's visible events
      query.createdBy = userId;
      query.isVisible = true;
    }

    const events = await Event.find(query)
      .populate('categoryId')
      .populate('createdBy', '-password')
      .sort({ startTime: 1 });

    res.json({
      success: true,
      count: events.length,
      events: events
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Error searching events',
      error: error.message
    });
  }
};
