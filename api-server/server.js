const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const morgan = require('morgan');
const compression = require('compression');
const { RateLimiterMemory } = require('rate-limiter-flexible');
const { createServer } = require('http');
const { Server } = require('socket.io');

// Import route modules
const authRoutes = require('./routes/auth');
const analyticsRoutes = require('./routes/analytics');
const notificationsRoutes = require('./routes/notifications');
const storageRoutes = require('./routes/storage');
const configRoutes = require('./routes/config');
const crashRoutes = require('./routes/crash');

// Import services
const DatabaseService = require('./services/database');
const RedisService = require('./services/redis');
const MinIOService = require('./services/minio');
const NotificationService = require('./services/notifications');

class FirebaseReplacementAPI {
  constructor() {
    this.app = express();
    this.server = createServer(this.app);
    this.io = new Server(this.server, {
      cors: {
        origin: "*",
        methods: ["GET", "POST"]
      }
    });
    
    this.rateLimiter = new RateLimiterMemory({
      keyPrefix: 'middleware',
      points: 100, // Number of requests
      duration: 60, // Per 60 seconds
    });
    
    this.initializeServices();
    this.setupMiddleware();
    this.setupRoutes();
    this.setupSocketIO();
  }

  async initializeServices() {
    try {
      // Initialize database connection
      this.db = new DatabaseService();
      await this.db.connect();
      console.log('✅ Database connected');

      // Initialize Redis connection
      this.redis = new RedisService();
      await this.redis.connect();
      console.log('✅ Redis connected');

      // Initialize MinIO connection
      this.minio = new MinIOService();
      await this.minio.connect();
      console.log('✅ MinIO connected');

      // Initialize notification services
      this.notifications = new NotificationService();
      await this.notifications.initialize();
      console.log('✅ Notifications initialized');

    } catch (error) {
      console.error('❌ Failed to initialize services:', error);
      process.exit(1);
    }
  }

  setupMiddleware() {
    // Security middleware
    this.app.use(helmet());
    
    // CORS middleware
    this.app.use(cors({
      origin: process.env.ALLOWED_ORIGINS?.split(',') || '*',
      credentials: true
    }));

    // Compression middleware
    this.app.use(compression());

    // Logging middleware
    this.app.use(morgan('combined'));

    // Rate limiting middleware
    this.app.use(async (req, res, next) => {
      try {
        await this.rateLimiter.consume(req.ip);
        next();
      } catch (rejRes) {
        res.status(429).json({
          error: 'Too Many Requests',
          retryAfter: Math.round(rejRes.msBeforeNext / 1000) || 1
        });
      }
    });

    // Body parsing middleware
    this.app.use(express.json({ limit: '10mb' }));
    this.app.use(express.urlencoded({ extended: true, limit: '10mb' }));

    // Request context middleware
    this.app.use((req, res, next) => {
      req.context = {
        db: this.db,
        redis: this.redis,
        minio: this.minio,
        notifications: this.notifications,
        io: this.io
      };
      next();
    });
  }

  setupRoutes() {
    // Health check
    this.app.get('/health', (req, res) => {
      res.json({
        status: 'healthy',
        timestamp: new Date().toISOString(),
        services: {
          database: this.db.isConnected(),
          redis: this.redis.isConnected(),
          minio: this.minio.isConnected()
        }
      });
    });

    // API routes
    this.app.use('/api/v1/auth', authRoutes);
    this.app.use('/api/v1/analytics', analyticsRoutes);
    this.app.use('/api/v1/notifications', notificationsRoutes);
    this.app.use('/api/v1/storage', storageRoutes);
    this.app.use('/api/v1/config', configRoutes);
    this.app.use('/api/v1/crash', crashRoutes);

    // Firebase-compatible endpoints
    this.app.use('/firebase/v1', require('./routes/firebase-compat'));

    // Error handling middleware
    this.app.use((err, req, res, next) => {
      console.error('Error:', err);
      res.status(500).json({
        error: 'Internal Server Error',
        message: process.env.NODE_ENV === 'development' ? err.message : 'Something went wrong'
      });
    });

    // 404 handler
    this.app.use('*', (req, res) => {
      res.status(404).json({
        error: 'Not Found',
        message: `Route ${req.originalUrl} not found`
      });
    });
  }

  setupSocketIO() {
    this.io.on('connection', (socket) => {
      console.log(`Client connected: ${socket.id}`);

      // Join user to their room
      socket.on('join', (userId) => {
        socket.join(`user_${userId}`);
        console.log(`User ${userId} joined room`);
      });

      // Handle real-time events
      socket.on('analytics_event', (data) => {
        this.handleAnalyticsEvent(socket, data);
      });

      socket.on('disconnect', () => {
        console.log(`Client disconnected: ${socket.id}`);
      });
    });
  }

  async handleAnalyticsEvent(socket, data) {
    try {
      // Store analytics event
      await this.db.query(
        'INSERT INTO analytics_events (user_id, event_type, event_data, created_at) VALUES ($1, $2, $3, $4)',
        [data.userId, data.eventType, JSON.stringify(data.eventData), new Date()]
      );

      // Broadcast to admin dashboard
      this.io.to('admin').emit('analytics_event', data);
    } catch (error) {
      console.error('Error handling analytics event:', error);
    }
  }

  start(port = 3000) {
    this.server.listen(port, () => {
      console.log(`🚀 Firebase Replacement API running on port ${port}`);
      console.log(`📊 Health check: http://localhost:${port}/health`);
      console.log(`📚 API Documentation: http://localhost:${port}/api/docs`);
    });
  }
}

// Start the server
const api = new FirebaseReplacementAPI();
api.start(process.env.PORT || 3000);

// Graceful shutdown
process.on('SIGTERM', async () => {
  console.log('SIGTERM received, shutting down gracefully');
  await api.db?.disconnect();
  await api.redis?.disconnect();
  process.exit(0);
});

process.on('SIGINT', async () => {
  console.log('SIGINT received, shutting down gracefully');
  await api.db?.disconnect();
  await api.redis?.disconnect();
  process.exit(0);
});

module.exports = api;
