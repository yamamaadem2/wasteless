class Validators {
  static String? validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) return 'Phone number is required';
    final digits = value.trim().replaceAll(' ', '');
    if (digits.length != 9) return 'Phone number must be exactly 9 digits';
    if (!digits.startsWith('7')) return 'Phone number must start with 7';
    if (!RegExp(r'^\d+$').hasMatch(digits)) return 'Phone number must contain digits only';
    return null;
  }

  static String? validateName(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) return '$fieldName is required';
    if (!RegExp(r"^[a-zA-Z\u0600-\u06FF\s'-]+$").hasMatch(value.trim())) {
      return '$fieldName must contain letters only';
    }
    if (value.trim().length < 2) return '$fieldName must be at least 2 characters';
    return null;
  }

  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) return 'Email is required';
    if (!RegExp(r'^[\w.-]+@[\w.-]+\.[a-zA-Z]{2,}$').hasMatch(value.trim())) {
      return 'Enter a valid email address';
    }
    // TODO: Check against Firestore that email is not already in use
    return null;
  }

  static String? validatePassword(String? value) {
    if (value == null || value.trim().isEmpty) return 'Password is required';
    if (value.length < 8) return 'Password must be at least 8 characters';
    if (!RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(value)) {
      return 'Password must contain at least one special character';
    }
    return null;
  }

  static String? validateConfirmPassword(String? value, String password) {
    if (value == null || value.trim().isEmpty) return 'Please confirm your password';
    if (value != password) return 'Passwords do not match';
    return null;
  }

  static String? validateArea(String? value) {
    if (value == null || value.trim().isEmpty) return 'Area is required';
    if (!RegExp(r"^[a-zA-Z\u0600-\u06FF\s'-]+$").hasMatch(value.trim())) {
      return 'Area must contain letters only';
    }
    return null;
  }

  static String? validateStreetName(String? value) {
    if (value == null || value.trim().isEmpty) return 'Street name is required';
    if (!RegExp(r"^[a-zA-Z\u0600-\u06FF\s'-]+$").hasMatch(value.trim())) {
      return 'Street name must contain letters only';
    }
    return null;
  }

  static String? validateBuildingNumber(String? value) {
    if (value == null || value.trim().isEmpty) return 'Building number is required';
    if (!RegExp(r'^\d+$').hasMatch(value.trim())) {
      return 'Building number must be numeric';
    }
    return null;
  }

  static String? validateZipCode(String? value) {
    if (value == null || value.trim().isEmpty) return null; // optional
    if (!RegExp(r'^\d{5}$').hasMatch(value.trim())) {
      return 'ZIP code must be exactly 5 digits';
    }
    return null;
  }

  static String? validateRegistrationNumber(String? value) {
    if (value == null || value.trim().isEmpty) return null; // optional
    if (!RegExp(r'^\d+$').hasMatch(value.trim())) {
      return 'Registration number must contain numbers only';
    }
    return null;
  }
}
