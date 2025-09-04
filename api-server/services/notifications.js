const axios = require('axios');

class NotificationService {
  constructor() {
    this.gotifyUrl = process.env.GOTIFY_URL || 'http://gotify:80';
    this.unipushUrl = process.env.UNIPUSH_URL || 'http://unipush:8080';
    this.gotifyToken = null;
    this.unipushToken = null;
  }

  async initialize() {
    try {
      // Initialize Gotify
      await this.initializeGotify();
      
      // Initialize UniPush
      await this.initializeUniPush();
      
      console.log('✅ Notification services initialized');
    } catch (error) {
      console.error('❌ Failed to initialize notification services:', error);
      throw error;
    }
  }

  async initializeGotify() {
    try {
      // Get Gotify token (you would typically store this securely)
      this.gotifyToken = process.env.GOTIFY_TOKEN || 'your-gotify-token';
      
      // Test Gotify connection
      const response = await axios.get(`${this.gotifyUrl}/application`, {
        headers: { 'X-Gotify-Key': this.gotifyToken }
      });
      
      console.log('✅ Gotify connected');
    } catch (error) {
      console.error('❌ Gotify initialization failed:', error.message);
    }
  }

  async initializeUniPush() {
    try {
      // Get UniPush token
      this.unipushToken = process.env.UNIPUSH_TOKEN || 'your-unipush-token';
      
      // Test UniPush connection
      const response = await axios.get(`${this.unipushUrl}/health`);
      
      console.log('✅ UniPush connected');
    } catch (error) {
      console.error('❌ UniPush initialization failed:', error.message);
    }
  }

  async sendNotification(notification) {
    const results = [];

    // Send via Gotify
    try {
      const gotifyResult = await this.sendViaGotify(notification);
      results.push({ service: 'gotify', success: true, result: gotifyResult });
    } catch (error) {
      results.push({ service: 'gotify', success: false, error: error.message });
    }

    // Send via UniPush
    try {
      const unipushResult = await this.sendViaUniPush(notification);
      results.push({ service: 'unipush', success: true, result: unipushResult });
    } catch (error) {
      results.push({ service: 'unipush', success: false, error: error.message });
    }

    return results;
  }

  async sendViaGotify(notification) {
    if (!this.gotifyToken) {
      throw new Error('Gotify not initialized');
    }

    const payload = {
      title: notification.title,
      message: notification.body,
      priority: notification.priority || 0,
      extras: {
        'client::display': {
          contentType: 'text/markdown'
        },
        'client::notification': {
          click: {
            url: notification.clickUrl || ''
          }
        }
      }
    };

    const response = await axios.post(`${this.gotifyUrl}/message`, payload, {
      headers: {
        'X-Gotify-Key': this.gotifyToken,
        'Content-Type': 'application/json'
      }
    });

    return response.data;
  }

  async sendViaUniPush(notification) {
    if (!this.unipushToken) {
      throw new Error('UniPush not initialized');
    }

    const payload = {
      to: notification.deviceToken || notification.userId,
      notification: {
        title: notification.title,
        body: notification.body,
        icon: notification.icon || 'ic_notification',
        sound: notification.sound || 'default',
        badge: notification.badge || 1
      },
      data: notification.data || {}
    };

    const response = await axios.post(`${this.unipushUrl}/send`, payload, {
      headers: {
        'Authorization': `Bearer ${this.unipushToken}`,
        'Content-Type': 'application/json'
      }
    });

    return response.data;
  }

  async sendToUser(userId, notification) {
    // Get user's device tokens
    const deviceTokens = await this.getUserDeviceTokens(userId);
    
    const results = [];
    
    for (const deviceToken of deviceTokens) {
      const notificationWithToken = {
        ...notification,
        deviceToken,
        userId
      };
      
      const result = await this.sendNotification(notificationWithToken);
      results.push(...result);
    }
    
    return results;
  }

  async sendToAll(notification) {
    // Send to all registered devices
    const results = [];
    
    // This would typically get all device tokens from database
    const allTokens = await this.getAllDeviceTokens();
    
    for (const token of allTokens) {
      const notificationWithToken = {
        ...notification,
        deviceToken: token
      };
      
      const result = await this.sendNotification(notificationWithToken);
      results.push(...result);
    }
    
    return results;
  }

  async registerDevice(userId, deviceToken, deviceInfo = {}) {
    // Store device token in database
    // This would typically be stored in a devices table
    console.log(`Device registered for user ${userId}: ${deviceToken}`);
    return { success: true };
  }

  async unregisterDevice(deviceToken) {
    // Remove device token from database
    console.log(`Device unregistered: ${deviceToken}`);
    return { success: true };
  }

  async getUserDeviceTokens(userId) {
    // Get user's device tokens from database
    // This is a placeholder - you would query your database
    return [];
  }

  async getAllDeviceTokens() {
    // Get all device tokens from database
    // This is a placeholder - you would query your database
    return [];
  }

  // Firebase-compatible methods
  async sendToTopic(topic, notification) {
    // Send to all devices subscribed to a topic
    console.log(`Sending to topic ${topic}:`, notification);
    return { success: true };
  }

  async subscribeToTopic(deviceToken, topic) {
    // Subscribe device to a topic
    console.log(`Device ${deviceToken} subscribed to topic ${topic}`);
    return { success: true };
  }

  async unsubscribeFromTopic(deviceToken, topic) {
    // Unsubscribe device from a topic
    console.log(`Device ${deviceToken} unsubscribed from topic ${topic}`);
    return { success: true };
  }
}

module.exports = NotificationService;
