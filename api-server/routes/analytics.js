const express = require('express');
const router = express.Router();
const Joi = require('joi');

// Validation schemas
const analyticsEventSchema = Joi.object({
  eventType: Joi.string().required(),
  eventData: Joi.object().optional(),
  sessionId: Joi.string().optional(),
  deviceInfo: Joi.object().optional(),
  userId: Joi.string().uuid().optional()
});

const performanceMetricSchema = Joi.object({
  metricName: Joi.string().required(),
  metricValue: Joi.number().required(),
  metricUnit: Joi.string().optional(),
  metadata: Joi.object().optional(),
  userId: Joi.string().uuid().optional()
});

// Track analytics event
router.post('/events', async (req, res) => {
  try {
    const { error, value } = analyticsEventSchema.validate(req.body);
    if (error) {
      return res.status(400).json({
        error: 'Validation Error',
        details: error.details[0].message
      });
    }

    const { eventType, eventData, sessionId, deviceInfo, userId } = value;

    // Store event in database
    const result = await req.context.db.query(
      `INSERT INTO analytics_events (user_id, event_type, event_data, session_id, device_info, created_at)
       VALUES ($1, $2, $3, $4, $5, $6)
       RETURNING id`,
      [
        userId || null,
        eventType,
        JSON.stringify(eventData || {}),
        sessionId || null,
        JSON.stringify(deviceInfo || {}),
        new Date()
      ]
    );

    // Emit real-time event
    req.context.io.emit('analytics_event', {
      id: result.rows[0].id,
      eventType,
      eventData,
      userId,
      timestamp: new Date().toISOString()
    });

    res.json({
      success: true,
      eventId: result.rows[0].id,
      message: 'Event tracked successfully'
    });

  } catch (error) {
    console.error('Error tracking analytics event:', error);
    res.status(500).json({
      error: 'Failed to track analytics event',
      message: error.message
    });
  }
});

// Track performance metric
router.post('/metrics', async (req, res) => {
  try {
    const { error, value } = performanceMetricSchema.validate(req.body);
    if (error) {
      return res.status(400).json({
        error: 'Validation Error',
        details: error.details[0].message
      });
    }

    const { metricName, metricValue, metricUnit, metadata, userId } = value;

    // Store metric in database
    const result = await req.context.db.query(
      `INSERT INTO performance_metrics (user_id, metric_name, metric_value, metric_unit, metadata, created_at)
       VALUES ($1, $2, $3, $4, $5, $6)
       RETURNING id`,
      [
        userId || null,
        metricName,
        metricValue,
        metricUnit || null,
        JSON.stringify(metadata || {}),
        new Date()
      ]
    );

    res.json({
      success: true,
      metricId: result.rows[0].id,
      message: 'Metric tracked successfully'
    });

  } catch (error) {
    console.error('Error tracking performance metric:', error);
    res.status(500).json({
      error: 'Failed to track performance metric',
      message: error.message
    });
  }
});

// Get analytics dashboard data
router.get('/dashboard', async (req, res) => {
  try {
    const { userId, startDate, endDate, groupBy = 'day' } = req.query;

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

    // Get event counts by type
    const eventCounts = await req.context.db.query(
      `SELECT event_type, COUNT(*) as count
       FROM analytics_events ${whereClause}
       GROUP BY event_type
       ORDER BY count DESC`,
      params
    );

    // Get events over time
    const timeGrouping = groupBy === 'hour' ? 'DATE_TRUNC(\'hour\', created_at)' : 
                        groupBy === 'day' ? 'DATE_TRUNC(\'day\', created_at)' :
                        'DATE_TRUNC(\'week\', created_at)';

    const eventsOverTime = await req.context.db.query(
      `SELECT ${timeGrouping} as time_period, COUNT(*) as event_count
       FROM analytics_events ${whereClause}
       GROUP BY ${timeGrouping}
       ORDER BY time_period`,
      params
    );

    // Get unique users
    const uniqueUsers = await req.context.db.query(
      `SELECT COUNT(DISTINCT user_id) as unique_users
       FROM analytics_events ${whereClause}`,
      params
    );

    // Get top events
    const topEvents = await req.context.db.query(
      `SELECT event_type, COUNT(*) as count
       FROM analytics_events ${whereClause}
       GROUP BY event_type
       ORDER BY count DESC
       LIMIT 10`,
      params
    );

    res.json({
      success: true,
      dashboard: {
        eventCounts: eventCounts.rows,
        eventsOverTime: eventsOverTime.rows,
        uniqueUsers: uniqueUsers.rows[0].unique_users,
        topEvents: topEvents.rows
      }
    });

  } catch (error) {
    console.error('Error fetching analytics dashboard:', error);
    res.status(500).json({
      error: 'Failed to fetch analytics dashboard',
      message: error.message
    });
  }
});

// Get user analytics
router.get('/user/:userId', async (req, res) => {
  try {
    const { userId } = req.params;
    const { startDate, endDate, limit = 100, offset = 0 } = req.query;

    let whereClause = 'WHERE user_id = $1';
    let params = [userId];
    let paramCount = 1;

    if (startDate) {
      whereClause += ` AND created_at >= $${++paramCount}`;
      params.push(startDate);
    }

    if (endDate) {
      whereClause += ` AND created_at <= $${++paramCount}`;
      params.push(endDate);
    }

    const events = await req.context.db.query(
      `SELECT id, event_type, event_data, session_id, device_info, created_at
       FROM analytics_events ${whereClause}
       ORDER BY created_at DESC
       LIMIT $${++paramCount} OFFSET $${++paramCount}`,
      [...params, parseInt(limit), parseInt(offset)]
    );

    // Get user summary
    const summary = await req.context.db.query(
      `SELECT 
         COUNT(*) as total_events,
         COUNT(DISTINCT event_type) as unique_event_types,
         COUNT(DISTINCT session_id) as unique_sessions,
         MIN(created_at) as first_event,
         MAX(created_at) as last_event
       FROM analytics_events ${whereClause}`,
      params
    );

    res.json({
      success: true,
      events: events.rows,
      summary: summary.rows[0],
      pagination: {
        limit: parseInt(limit),
        offset: parseInt(offset),
        total: events.rows.length
      }
    });

  } catch (error) {
    console.error('Error fetching user analytics:', error);
    res.status(500).json({
      error: 'Failed to fetch user analytics',
      message: error.message
    });
  }
});

// Get performance metrics
router.get('/metrics', async (req, res) => {
  try {
    const { userId, metricName, startDate, endDate } = req.query;

    let whereClause = '';
    let params = [];
    let paramCount = 0;

    if (userId) {
      whereClause += ` WHERE user_id = $${++paramCount}`;
      params.push(userId);
    }

    if (metricName) {
      whereClause += whereClause ? ` AND metric_name = $${++paramCount}` : ` WHERE metric_name = $${++paramCount}`;
      params.push(metricName);
    }

    if (startDate) {
      whereClause += whereClause ? ` AND created_at >= $${++paramCount}` : ` WHERE created_at >= $${++paramCount}`;
      params.push(startDate);
    }

    if (endDate) {
      whereClause += whereClause ? ` AND created_at <= $${++paramCount}` : ` WHERE created_at <= $${++paramCount}`;
      params.push(endDate);
    }

    const metrics = await req.context.db.query(
      `SELECT metric_name, metric_value, metric_unit, metadata, created_at
       FROM performance_metrics ${whereClause}
       ORDER BY created_at DESC`,
      params
    );

    // Get metric summary
    const summary = await req.context.db.query(
      `SELECT 
         metric_name,
         COUNT(*) as count,
         AVG(metric_value) as avg_value,
         MIN(metric_value) as min_value,
         MAX(metric_value) as max_value,
         STDDEV(metric_value) as stddev_value
       FROM performance_metrics ${whereClause}
       GROUP BY metric_name`,
      params
    );

    res.json({
      success: true,
      metrics: metrics.rows,
      summary: summary.rows
    });

  } catch (error) {
    console.error('Error fetching performance metrics:', error);
    res.status(500).json({
      error: 'Failed to fetch performance metrics',
      message: error.message
    });
  }
});

// Export analytics data
router.get('/export', async (req, res) => {
  try {
    const { userId, startDate, endDate, format = 'json' } = req.query;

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

    const events = await req.context.db.query(
      `SELECT user_id, event_type, event_data, session_id, device_info, created_at
       FROM analytics_events ${whereClause}
       ORDER BY created_at`,
      params
    );

    if (format === 'csv') {
      // Convert to CSV
      const csv = convertToCSV(events.rows);
      res.setHeader('Content-Type', 'text/csv');
      res.setHeader('Content-Disposition', 'attachment; filename=analytics_export.csv');
      res.send(csv);
    } else {
      // Return as JSON
      res.json({
        success: true,
        data: events.rows,
        exportInfo: {
          totalRecords: events.rows.length,
          exportDate: new Date().toISOString(),
          format: 'json'
        }
      });
    }

  } catch (error) {
    console.error('Error exporting analytics data:', error);
    res.status(500).json({
      error: 'Failed to export analytics data',
      message: error.message
    });
  }
});

// Helper function to convert to CSV
function convertToCSV(data) {
  if (data.length === 0) return '';

  const headers = Object.keys(data[0]);
  const csvContent = [
    headers.join(','),
    ...data.map(row => 
      headers.map(header => {
        const value = row[header];
        if (typeof value === 'object') {
          return `"${JSON.stringify(value).replace(/"/g, '""')}"`;
        }
        return `"${String(value).replace(/"/g, '""')}"`;
      }).join(',')
    )
  ].join('\n');

  return csvContent;
}

module.exports = router;
