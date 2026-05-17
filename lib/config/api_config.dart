class ApiConfig {
  static const bool isPhysicalDevice = true; // true pour tel physique, false pour émulateur
  
  static String get baseUrl {
    if (isPhysicalDevice) {
      return 'http://192.168.11.109:8000/api';
    } else {
      return 'http://10.0.2.2:8000/api';
    }
  }
// Remplace X par ton IP réelle
  // 10.0.2.2 = localhost sur émulateur Android
  // Sur appareil physique, remplace par ton IP local ex: http://192.168.1.X:8000/api
  
  static const String register = '/auth/register';
  static const String login = '/auth/login';
  static const String verifyOtp = '/auth/verify-otp';
  static const String logout = '/auth/logout';
  static const String me = '/auth/me';
  static const String updateProfile = '/auth/profile';
  
  static const String vehicles = '/vehicles';
  static const String sessions = '/sessions';
  static const String repairs = '/repairs';
  static const String reminders = '/reminders';
  static const String notifications = '/notifications';
}