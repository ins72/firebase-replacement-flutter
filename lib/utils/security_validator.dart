import 'dart:convert';
import 'dart:io';
import 'package:url_launcher/url_launcher.dart';
import '../utils/logger.dart';
import '../utils/error_handler.dart';

class SecurityValidator {
  static final SecurityValidator _instance = SecurityValidator._internal();
  static SecurityValidator get instance => _instance;
  SecurityValidator._internal();

  // Dangerous URL patterns
  static const List<String> _dangerousPatterns = [
    'javascript:',
    'data:',
    'vbscript:',
    'file:',
    'ftp:',
    'chrome:',
    'chrome-extension:',
    'moz-extension:',
    'ms-appx:',
    'ms-appx-web:',
    'about:',
    'chrome-devtools:',
    'chrome-search:',
    'chrome-settings:',
    'chrome://',
    'chrome-extension://',
    'moz-extension://',
    'ms-appx://',
    'ms-appx-web://',
    'about://',
  ];

  // Suspicious URL patterns
  static const List<String> _suspiciousPatterns = [
    'bit.ly',
    'tinyurl.com',
    'goo.gl',
    't.co',
    'ow.ly',
    'short.link',
    'is.gd',
    'v.gd',
    'clck.ru',
    'cutt.ly',
  ];

  // Known malicious domains (this would typically be loaded from a remote source)
  static const List<String> _maliciousDomains = [
    'malware.example.com',
    'phishing.example.com',
    'scam.example.com',
  ];

  // Allowed content types
  static const List<String> _allowedContentTypes = [
    'text/html',
    'text/css',
    'application/javascript',
    'text/javascript',
    'application/json',
    'text/plain',
    'image/jpeg',
    'image/png',
    'image/gif',
    'image/webp',
    'image/svg+xml',
    'font/woff',
    'font/woff2',
    'font/ttf',
    'font/otf',
    'video/mp4',
    'video/webm',
    'audio/mp3',
    'audio/wav',
    'application/pdf',
  ];

  // Maximum content size limits (in bytes)
  static const Map<String, int> _maxContentSizes = {
    'text/html': 10 * 1024 * 1024, // 10MB
    'text/css': 2 * 1024 * 1024,   // 2MB
    'application/javascript': 5 * 1024 * 1024, // 5MB
    'text/javascript': 5 * 1024 * 1024, // 5MB
    'application/json': 1 * 1024 * 1024, // 1MB
    'text/plain': 1 * 1024 * 1024, // 1MB
    'image/jpeg': 20 * 1024 * 1024, // 20MB
    'image/png': 20 * 1024 * 1024,  // 20MB
    'image/gif': 20 * 1024 * 1024,  // 20MB
    'image/webp': 20 * 1024 * 1024, // 20MB
    'image/svg+xml': 5 * 1024 * 1024, // 5MB
    'font/woff': 5 * 1024 * 1024,   // 5MB
    'font/woff2': 5 * 1024 * 1024,  // 5MB
    'font/ttf': 5 * 1024 * 1024,    // 5MB
    'font/otf': 5 * 1024 * 1024,    // 5MB
    'video/mp4': 100 * 1024 * 1024, // 100MB
    'video/webm': 100 * 1024 * 1024, // 100MB
    'audio/mp3': 50 * 1024 * 1024,  // 50MB
    'audio/wav': 50 * 1024 * 1024,  // 50MB
    'application/pdf': 50 * 1024 * 1024, // 50MB
  };

  /// Validates if a URL is safe to load
  SecurityValidationResult validateUrl(String url) {
    try {
      final uri = Uri.parse(url);
      
      // Check for dangerous protocols
      if (_isDangerousProtocol(uri.scheme)) {
        Logger.instance.logSecurityEvent('Dangerous protocol detected', data: {
          'url': url,
          'scheme': uri.scheme,
        });
        return SecurityValidationResult(
          isValid: false,
          reason: 'Dangerous protocol: ${uri.scheme}',
          severity: SecuritySeverity.high,
        );
      }

      // Check for suspicious patterns
      if (_isSuspiciousUrl(url)) {
        Logger.instance.logSecurityEvent('Suspicious URL pattern detected', data: {
          'url': url,
          'pattern': _getSuspiciousPattern(url),
        });
        return SecurityValidationResult(
          isValid: false,
          reason: 'Suspicious URL pattern detected',
          severity: SecuritySeverity.medium,
        );
      }

      // Check for malicious domains
      if (_isMaliciousDomain(uri.host)) {
        Logger.instance.logSecurityEvent('Malicious domain detected', data: {
          'url': url,
          'domain': uri.host,
        });
        return SecurityValidationResult(
          isValid: false,
          reason: 'Malicious domain: ${uri.host}',
          severity: SecuritySeverity.high,
        );
      }

      // Check URL length
      if (url.length > 2048) {
        Logger.instance.logSecurityEvent('URL too long', data: {
          'url': url,
          'length': url.length,
        });
        return SecurityValidationResult(
          isValid: false,
          reason: 'URL too long (${url.length} characters)',
          severity: SecuritySeverity.medium,
        );
      }

      // Check for valid hostname
      if (!_isValidHostname(uri.host)) {
        Logger.instance.logSecurityEvent('Invalid hostname', data: {
          'url': url,
          'hostname': uri.host,
        });
        return SecurityValidationResult(
          isValid: false,
          reason: 'Invalid hostname: ${uri.host}',
          severity: SecuritySeverity.medium,
        );
      }

      return SecurityValidationResult(
        isValid: true,
        reason: 'URL is safe',
        severity: SecuritySeverity.low,
      );
    } catch (e) {
      Logger.instance.logSecurityEvent('URL validation error', data: {
        'url': url,
        'error': e.toString(),
      });
      return SecurityValidationResult(
        isValid: false,
        reason: 'Invalid URL format: $e',
        severity: SecuritySeverity.medium,
      );
    }
  }

  /// Validates if content is safe to cache
  SecurityValidationResult validateContent(String content, String contentType) {
    try {
      // Check content type
      if (!_isAllowedContentType(contentType)) {
        Logger.instance.logSecurityEvent('Disallowed content type', data: {
          'contentType': contentType,
        });
        return SecurityValidationResult(
          isValid: false,
          reason: 'Disallowed content type: $contentType',
          severity: SecuritySeverity.medium,
        );
      }

      // Check content size
      final contentSize = utf8.encode(content).length;
      final maxSize = _maxContentSizes[contentType] ?? 1024 * 1024; // 1MB default
      
      if (contentSize > maxSize) {
        Logger.instance.logSecurityEvent('Content too large', data: {
          'contentType': contentType,
          'size': contentSize,
          'maxSize': maxSize,
        });
        return SecurityValidationResult(
          isValid: false,
          reason: 'Content too large: ${contentSize} bytes (max: $maxSize)',
          severity: SecuritySeverity.medium,
        );
      }

      // Check for malicious content patterns
      if (_containsMaliciousContent(content)) {
        Logger.instance.logSecurityEvent('Malicious content detected', data: {
          'contentType': contentType,
          'pattern': _getMaliciousPattern(content),
        });
        return SecurityValidationResult(
          isValid: false,
          reason: 'Malicious content detected',
          severity: SecuritySeverity.high,
        );
      }

      // Check for suspicious JavaScript
      if (contentType.contains('javascript') && _containsSuspiciousJavaScript(content)) {
        Logger.instance.logSecurityEvent('Suspicious JavaScript detected', data: {
          'contentType': contentType,
        });
        return SecurityValidationResult(
          isValid: false,
          reason: 'Suspicious JavaScript detected',
          severity: SecuritySeverity.high,
        );
      }

      return SecurityValidationResult(
        isValid: true,
        reason: 'Content is safe',
        severity: SecuritySeverity.low,
      );
    } catch (e) {
      Logger.instance.logSecurityEvent('Content validation error', data: {
        'contentType': contentType,
        'error': e.toString(),
      });
      return SecurityValidationResult(
        isValid: false,
        reason: 'Content validation error: $e',
        severity: SecuritySeverity.medium,
      );
    }
  }

  /// Validates if headers are safe
  SecurityValidationResult validateHeaders(Map<String, String> headers) {
    try {
      final dangerousHeaders = [
        'x-frame-options',
        'x-content-type-options',
        'x-xss-protection',
        'content-security-policy',
        'strict-transport-security',
      ];

      for (final header in headers.keys) {
        final lowerHeader = header.toLowerCase();
        
        // Check for suspicious header names
        if (_isSuspiciousHeaderName(lowerHeader)) {
          Logger.instance.logSecurityEvent('Suspicious header name', data: {
            'header': header,
          });
          return SecurityValidationResult(
            isValid: false,
            reason: 'Suspicious header name: $header',
            severity: SecuritySeverity.medium,
          );
        }

        // Check for suspicious header values
        if (_isSuspiciousHeaderValue(header, headers[header]!)) {
          Logger.instance.logSecurityEvent('Suspicious header value', data: {
            'header': header,
            'value': headers[header],
          });
          return SecurityValidationResult(
            isValid: false,
            reason: 'Suspicious header value for $header',
            severity: SecuritySeverity.medium,
          );
        }
      }

      return SecurityValidationResult(
        isValid: true,
        reason: 'Headers are safe',
        severity: SecuritySeverity.low,
      );
    } catch (e) {
      Logger.instance.logSecurityEvent('Header validation error', data: {
        'error': e.toString(),
      });
      return SecurityValidationResult(
        isValid: false,
        reason: 'Header validation error: $e',
        severity: SecuritySeverity.medium,
      );
    }
  }

  bool _isDangerousProtocol(String scheme) {
    return _dangerousPatterns.any((pattern) => scheme.toLowerCase().startsWith(pattern.replaceAll(':', '')));
  }

  bool _isSuspiciousUrl(String url) {
    return _suspiciousPatterns.any((pattern) => url.toLowerCase().contains(pattern));
  }

  String? _getSuspiciousPattern(String url) {
    return _suspiciousPatterns.firstWhere(
      (pattern) => url.toLowerCase().contains(pattern),
      orElse: () => '',
    );
  }

  bool _isMaliciousDomain(String host) {
    return _maliciousDomains.any((domain) => host.toLowerCase().contains(domain));
  }

  bool _isValidHostname(String hostname) {
    if (hostname.isEmpty) return false;
    if (hostname.length > 253) return false;
    
    // Check for valid characters
    final validChars = RegExp(r'^[a-zA-Z0-9.-]+$');
    if (!validChars.hasMatch(hostname)) return false;
    
    // Check for valid TLD
    final parts = hostname.split('.');
    if (parts.length < 2) return false;
    
    final tld = parts.last;
    if (tld.length < 2) return false;
    
    return true;
  }

  bool _isAllowedContentType(String contentType) {
    return _allowedContentTypes.any((type) => contentType.toLowerCase().contains(type));
  }

  bool _containsMaliciousContent(String content) {
    final maliciousPatterns = [
      RegExp(r'<script[^>]*>.*?</script>', caseSensitive: false),
      RegExp(r'javascript:', caseSensitive: false),
      RegExp(r'vbscript:', caseSensitive: false),
      RegExp(r'data:text/html', caseSensitive: false),
      RegExp(r'<iframe[^>]*>', caseSensitive: false),
      RegExp(r'<object[^>]*>', caseSensitive: false),
      RegExp(r'<embed[^>]*>', caseSensitive: false),
      RegExp(r'<link[^>]*>', caseSensitive: false),
      RegExp(r'<meta[^>]*>', caseSensitive: false),
    ];

    return maliciousPatterns.any((pattern) => pattern.hasMatch(content));
  }

  String? _getMaliciousPattern(String content) {
    final maliciousPatterns = [
      RegExp(r'<script[^>]*>.*?</script>', caseSensitive: false),
      RegExp(r'javascript:', caseSensitive: false),
      RegExp(r'vbscript:', caseSensitive: false),
      RegExp(r'data:text/html', caseSensitive: false),
      RegExp(r'<iframe[^>]*>', caseSensitive: false),
      RegExp(r'<object[^>]*>', caseSensitive: false),
      RegExp(r'<embed[^>]*>', caseSensitive: false),
      RegExp(r'<link[^>]*>', caseSensitive: false),
      RegExp(r'<meta[^>]*>', caseSensitive: false),
    ];

    for (final pattern in maliciousPatterns) {
      if (pattern.hasMatch(content)) {
        return pattern.pattern;
      }
    }
    return null;
  }

  bool _containsSuspiciousJavaScript(String content) {
    final suspiciousPatterns = [
      RegExp(r'eval\s*\(', caseSensitive: false),
      RegExp(r'Function\s*\(', caseSensitive: false),
      RegExp(r'setTimeout\s*\(', caseSensitive: false),
      RegExp(r'setInterval\s*\(', caseSensitive: false),
      RegExp(r'document\.write\s*\(', caseSensitive: false),
      RegExp(r'document\.writeln\s*\(', caseSensitive: false),
      RegExp(r'innerHTML\s*=', caseSensitive: false),
      RegExp(r'outerHTML\s*=', caseSensitive: false),
      RegExp(r'location\.href\s*=', caseSensitive: false),
      RegExp(r'location\.replace\s*\(', caseSensitive: false),
      RegExp(r'window\.open\s*\(', caseSensitive: false),
      RegExp(r'window\.location\s*=', caseSensitive: false),
    ];

    return suspiciousPatterns.any((pattern) => pattern.hasMatch(content));
  }

  bool _isSuspiciousHeaderName(String headerName) {
    final suspiciousPatterns = [
      'x-forwarded-for',
      'x-real-ip',
      'x-originating-ip',
      'x-remote-ip',
      'x-remote-addr',
      'x-client-ip',
      'x-cluster-client-ip',
      'x-http-client-ip',
      'x-forwarded',
      'x-forwarded-for',
      'x-forwarded-host',
      'x-forwarded-proto',
      'x-forwarded-port',
      'x-forwarded-scheme',
      'x-forwarded-server',
      'x-forwarded-uri',
      'x-forwarded-path',
      'x-forwarded-query',
      'x-forwarded-fragment',
      'x-forwarded-user',
      'x-forwarded-password',
      'x-forwarded-token',
      'x-forwarded-key',
      'x-forwarded-secret',
      'x-forwarded-auth',
      'x-forwarded-authorization',
      'x-forwarded-bearer',
      'x-forwarded-oauth',
      'x-forwarded-jwt',
      'x-forwarded-session',
      'x-forwarded-cookie',
      'x-forwarded-csrf',
      'x-forwarded-xsrf',
      'x-forwarded-captcha',
      'x-forwarded-recaptcha',
      'x-forwarded-hcaptcha',
      'x-forwarded-turnstile',
      'x-forwarded-verification',
      'x-forwarded-validation',
      'x-forwarded-sanitization',
      'x-forwarded-encoding',
      'x-forwarded-compression',
      'x-forwarded-encryption',
      'x-forwarded-hashing',
      'x-forwarded-signing',
      'x-forwarded-verification',
      'x-forwarded-validation',
      'x-forwarded-sanitization',
      'x-forwarded-encoding',
      'x-forwarded-compression',
      'x-forwarded-encryption',
      'x-forwarded-hashing',
      'x-forwarded-signing',
    ];

    return suspiciousPatterns.contains(headerName);
  }

  bool _isSuspiciousHeaderValue(String headerName, String headerValue) {
    // Check for suspicious values in specific headers
    if (headerName.toLowerCase() == 'user-agent') {
      return _isSuspiciousUserAgent(headerValue);
    }
    
    if (headerName.toLowerCase() == 'referer') {
      return _isSuspiciousReferer(headerValue);
    }
    
    if (headerName.toLowerCase() == 'origin') {
      return _isSuspiciousOrigin(headerValue);
    }
    
    return false;
  }

  bool _isSuspiciousUserAgent(String userAgent) {
    final suspiciousPatterns = [
      'bot',
      'crawler',
      'spider',
      'scraper',
      'scanner',
      'probe',
      'test',
      'hack',
      'exploit',
      'inject',
      'sql',
      'xss',
      'csrf',
      'lfi',
      'rfi',
      'xxe',
      'ssrf',
      'ldap',
      'nosql',
      'mongodb',
      'redis',
      'memcached',
      'elasticsearch',
      'solr',
      'lucene',
      'apache',
      'nginx',
      'iis',
      'tomcat',
      'jetty',
      'undertow',
      'netty',
      'vertx',
      'akka',
      'play',
      'spring',
      'struts',
      'hibernate',
      'mybatis',
      'jpa',
      'jdbc',
      'odbc',
      'jndi',
      'ldap',
      'ad',
      'kerberos',
      'oauth',
      'saml',
      'jwt',
      'jwe',
      'jws',
      'jwk',
      'jwa',
      'jca',
      'jce',
      'jks',
      'p12',
      'pfx',
      'pem',
      'der',
      'crt',
      'cer',
      'key',
      'csr',
      'p7b',
      'p7c',
      'p7m',
      'p7s',
      'p8',
      'p10',
      'p12',
      'pfx',
      'jks',
      'keystore',
      'truststore',
      'cacerts',
      'cacerts',
      'cacerts',
    ];

    return suspiciousPatterns.any((pattern) => userAgent.toLowerCase().contains(pattern));
  }

  bool _isSuspiciousReferer(String referer) {
    return _isSuspiciousUrl(referer);
  }

  bool _isSuspiciousOrigin(String origin) {
    return _isSuspiciousUrl(origin);
  }
}

class SecurityValidationResult {
  final bool isValid;
  final String reason;
  final SecuritySeverity severity;

  SecurityValidationResult({
    required this.isValid,
    required this.reason,
    required this.severity,
  });
}

enum SecuritySeverity {
  low,
  medium,
  high,
  critical,
}
