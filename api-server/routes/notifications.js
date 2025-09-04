const express = require('express');
const router = express.Router();
const Joi = require('joi');

// Validation schemas
const sendNotificationSchema = Joi.object({
  title: Joi.string().required(),
  body: Joi.string().required(),
  data: Joi.object().optional(),
  userId: Joi.string().uuid().optional(),
  deviceToken: Joi.string().optional(),
  topic: Joi.string().optional(),
  priority: Joi.number().min(0).max(10).optional(),
  clickUrl: Joi.string().uri().optional(),
  icon: Joi.string().optional(),
  sound: Joi.string().optional(),
  badge: Joi.number().optional()
});

const registerDeviceSchema = Joi.object({
  deviceToken: Joi.string().required(),
  deviceInfo: Joi.object().optional()
});

// Send notification
router.post('/send', async (req, res) => {
  try {
    const { error, value } = sendNotificationSchema.validate(req.body);
    if (error) {
      return res.status(400).json({
        error: 'Validation Error',
        details: error.details[0].message
      });
    }

    const { userId, deviceToken, topic, ...notification } = value;

    let results;

    if (topic) {
      // Send to topic
      results = await req.context.notifications.sendToTopic(topic, notification);
    } else if (userId) {
      // Send to specific user
      results = await req.context.notifications.sendToUser(userId, notification);
    } else if (deviceToken) {
      // Send to specific device
      results = await req.context.notifications.sendNotification({
        ...notification,
        deviceToken
      });
    } else {
      // Send to all
      results = await req.context.notifications.sendToAll(notification);
    }

    // Store notification in database
    await req.context.db.query(
      'INSERT INTO notifications (user_id, title, body, data, notification_type, sent_at) VALUES ($1, $2, $3, $4, $5, $6)',
      [
        userId || null,
        notification.title,
        notification.body,
        JSON.stringify(notification.data || {}),
        'push',
        new Date()
      ]
    );

    res.json({
      success: true,
      results,
      message: 'Notification sent successfully'
    });

  } catch (error) {
    console.error('Error sending notification:', error);
    res.status(500).json({
      error: 'Failed to send notification',
      message: error.message
    });
  }
});

// Register device
router.post('/register-device', async (req, res) => {
  try {
    const { error, value } = registerDeviceSchema.validate(req.body);
    if (error) {
      return res.status(400).json({
        error: 'Validation Error',
        details: error.details[0].message
      });
    }

    const { deviceToken, deviceInfo } = value;
    const userId = req.user?.id; // Assuming user is authenticated

    if (!userId) {
      return res.status(401).json({
        error: 'Unauthorized',
        message: 'User must be authenticated to register device'
      });
    }

    const result = await req.context.notifications.registerDevice(
      userId,
      deviceToken,
      deviceInfo
    );

    res.json({
      success: true,
      message: 'Device registered successfully',
      result
    });

  } catch (error) {
    console.error('Error registering device:', error);
    res.status(500).json({
      error: 'Failed to register device',
      message: error.message
    });
  }
});

// Unregister device
router.delete('/unregister-device/:deviceToken', async (req, res) => {
  try {
    const { deviceToken } = req.params;

    if (!deviceToken) {
      return res.status(400).json({
        error: 'Device token is required'
      });
    }

    const result = await req.context.notifications.unregisterDevice(deviceToken);

    res.json({
      success: true,
      message: 'Device unregistered successfully',
      result
    });

  } catch (error) {
    console.error('Error unregistering device:', error);
    res.status(500).json({
      error: 'Failed to unregister device',
      message: error.message
    });
  }
});

// Subscribe to topic
router.post('/subscribe-topic', async (req, res) => {
  try {
    const { deviceToken, topic } = req.body;

    if (!deviceToken || !topic) {
      return res.status(400).json({
        error: 'Device token and topic are required'
      });
    }

    const result = await req.context.notifications.subscribeToTopic(deviceToken, topic);

    res.json({
      success: true,
      message: 'Subscribed to topic successfully',
      result
    });

  } catch (error) {
    console.error('Error subscribing to topic:', error);
    res.status(500).json({
      error: 'Failed to subscribe to topic',
      message: error.message
    });
  }
});

// Unsubscribe from topic
router.post('/unsubscribe-topic', async (req, res) => {
  try {
    const { deviceToken, topic } = req.body;

    if (!deviceToken || !topic) {
      return res.status(400).json({
        error: 'Device token and topic are required'
      });
    }

    const result = await req.context.notifications.unsubscribeFromTopic(deviceToken, topic);

    res.json({
      success: true,
      message: 'Unsubscribed from topic successfully',
      result
    });

  } catch (error) {
    console.error('Error unsubscribing from topic:', error);
    res.status(500).json({
      error: 'Failed to unsubscribe from topic',
      message: error.message
    });
  }
});

// Get user notifications
router.get('/user/:userId', async (req, res) => {
  try {
    const { userId } = req.params;
    const { limit = 50, offset = 0 } = req.query;

    const result = await req.context.db.query(
      `SELECT id, title, body, data, notification_type, sent_at, delivered_at, read_at, created_at
       FROM notifications 
       WHERE user_id = $1 
       ORDER BY created_at DESC 
       LIMIT $2 OFFSET $3`,
      [userId, parseInt(limit), parseInt(offset)]
    );

    res.json({
      success: true,
      notifications: result.rows,
      pagination: {
        limit: parseInt(limit),
        offset: parseInt(offset),
        total: result.rows.length
      }
    });

  } catch (error) {
    console.error('Error fetching notifications:', error);
    res.status(500).json({
      error: 'Failed to fetch notifications',
      message: error.message
    });
  }
});

// Mark notification as read
router.patch('/:notificationId/read', async (req, res) => {
  try {
    const { notificationId } = req.params;

    await req.context.db.query(
      'UPDATE notifications SET read_at = $1 WHERE id = $2',
      [new Date(), notificationId]
    );

    res.json({
      success: true,
      message: 'Notification marked as read'
    });

  } catch (error) {
    console.error('Error marking notification as read:', error);
    res.status(500).json({
      error: 'Failed to mark notification as read',
      message: error.message
    });
  }
});

// Get notification statistics
router.get('/stats', async (req, res) => {
  try {
    const { userId, startDate, endDate } = req.query;

    let whereClause = '';
    let params = [];
    let paramCount = 0;

    if (userId) {
      whereClause += ` WHERE user_id = $${++paramCount}`;
      params.push(userId);
    }

    if (startDate) {
      whereClause += whereClause ? ` AND created_at >= $${++paramCount}` : ` WHERE created_at >= $${++paramCount}`;
      params.push(startDate);
    }

    if (endDate) {
      whereClause += whereClause ? ` AND created_at <= $${++paramCount}` : ` WHERE created_at <= $${++paramCount}`;
      params.push(endDate);
    }

    const stats = await req.context.db.query(
      `SELECT 
         COUNT(*) as total_notifications,
         COUNT(CASE WHEN sent_at IS NOT NULL THEN 1 END) as sent_notifications,
         COUNT(CASE WHEN delivered_at IS NOT NULL THEN 1 END) as delivered_notifications,
         COUNT(CASE WHEN read_at IS NOT NULL THEN 1 END) as read_notifications,
         AVG(EXTRACT(EPOCH FROM (delivered_at - sent_at))) as avg_delivery_time_seconds
       FROM notifications ${whereClause}`,
      params
    );

    res.json({
      success: true,
      statistics: stats.rows[0]
    });

  } catch (error) {
    console.error('Error fetching notification statistics:', error);
    res.status(500).json({
      error: 'Failed to fetch notification statistics',
      message: error.message
    });
  }
});

module.exports = router;
