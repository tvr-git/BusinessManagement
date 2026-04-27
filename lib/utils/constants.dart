class AppConstants {
  // App Info
  static const String appName = 'HRFlow Mobile';
  static const String appVersion = '1.0.0';
  
  // User Roles
  static const String roleEmployee = 'employee';
  static const String roleManager = 'manager';
  static const String roleAdmin = 'admin';
  
  // Leave Types
  static const int defaultCasualLeave = 12;
  static const int defaultSickLeave = 10;
  static const int defaultEmergencyLeave = 5;
  
  // Task Priorities
  static const String priorityLow = 'low';
  static const String priorityMedium = 'medium';
  static const String priorityHigh = 'high';
  static const String priorityUrgent = 'urgent';
  
  // Status Values
  static const String statusPending = 'pending';
  static const String statusApproved = 'approved';
  static const String statusRejected = 'rejected';
  static const String statusCancelled = 'cancelled';
  static const String statusInProgress = 'in_progress';
  static const String statusCompleted = 'completed';
  
  // Storage Buckets
  static const String bucketProfilePhotos = 'profile-photos';
  static const String bucketDocuments = 'documents';
  
  // Date Formats
  static const String dateFormatDisplay = 'MMM dd, yyyy';
  static const String dateFormatFull = 'MMMM dd, yyyy';
  static const String dateTimeFormat = 'MMM dd, yyyy HH:mm';
  
  // Pagination
  static const int defaultPageSize = 20;
  
  // Timeouts
  static const int networkTimeoutSeconds = 30;
  
  // Validation
  static const int minPasswordLength = 6;
  static const int maxPasswordLength = 50;
}
