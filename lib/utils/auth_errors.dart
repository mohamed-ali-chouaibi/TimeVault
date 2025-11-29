class AuthErrors {
  static String getErrorMessage(dynamic error) {
    final errorString = error.toString().toLowerCase();
    
    if (errorString.contains('invalid login credentials')) {
      return 'Invalid email or password. Please try again.';
    }
    
    if (errorString.contains('user already registered')) {
      return 'This email is already registered. Try logging in instead.';
    }
    
    if (errorString.contains('email not confirmed')) {
      return 'Please confirm your email address before logging in.';
    }
    
    if (errorString.contains('invalid email')) {
      return 'Please enter a valid email address.';
    }
    
    if (errorString.contains('password should be at least')) {
      return 'Password must be at least 6 characters long.';
    }
    
    if (errorString.contains('network')) {
      return 'Network error. Please check your internet connection.';
    }
    
    if (errorString.contains('timeout')) {
      return 'Request timed out. Please try again.';
    }
    
    if (errorString.contains('too many requests')) {
      return 'Too many attempts. Please wait a moment and try again.';
    }
    
    // Default error message
    return 'An error occurred. Please try again later.';
  }
}
