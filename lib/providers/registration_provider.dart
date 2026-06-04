import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Provider to hold registration data across multiple steps
class RegistrationProvider extends ChangeNotifier {
  // Customer registration data
  String? _customerFirstName;
  String? _customerLastName;
  String? _customerGender;
  String? _customerPhone;
  String? _customerArea;
  String? _customerStreetName;
  String? _customerBuildingNumber;
  String? _customerZipCode;
  double? _customerLatitude;
  double? _customerLongitude;
  String? _customerEmail;
  String? _customerPassword;

  // Business registration data
  String? _businessName;
  String? _businessRegistrationNumber;
  String? _businessType;
  String? _businessPhone;
  TimeOfDay? _openingTime;
  TimeOfDay? _closingTime;
  String? _businessArea;
  String? _businessStreetName;
  String? _businessBuildingNumber;
  double? _businessLatitude;
  double? _businessLongitude;
  Uint8List? _businessLogoBytes;
  String? _businessLogoMimeType;
  String? _businessEmail;
  String? _businessPassword;

  // Charity registration data
  String? _charityOrganizationName;
  String? _charityRegistrationNumber;
  String? _charityPhone;
  String? _charityArea;
  String? _charityStreetName;
  String? _charityBuildingNumber;
  Uint8List? _charityLogoBytes;
  String? _charityLogoMimeType;
  String? _charityEmail;
  String? _charityPassword;

  // Getters for Customer
  String? get customerFirstName => _customerFirstName;
  String? get customerLastName => _customerLastName;
  String? get customerGender => _customerGender;
  String? get customerPhone => _customerPhone;
  String? get customerArea => _customerArea;
  String? get customerStreetName => _customerStreetName;
  String? get customerBuildingNumber => _customerBuildingNumber;
  String? get customerZipCode => _customerZipCode;
  double? get customerLatitude => _customerLatitude;
  double? get customerLongitude => _customerLongitude;
  String? get customerEmail => _customerEmail;
  String? get customerPassword => _customerPassword;

  // Setters for Customer
  void setCustomerStep1(String firstName, String lastName, String gender, String phone) {
    _customerFirstName = firstName;
    _customerLastName = lastName;
    _customerGender = gender;
    _customerPhone = phone;
    notifyListeners();
  }

  void setCustomerStep2(String area, String streetName, String buildingNumber, String? zipCode, {double? latitude, double? longitude}) {
    _customerArea = area;
    _customerStreetName = streetName;
    _customerBuildingNumber = buildingNumber;
    _customerZipCode = zipCode;
    _customerLatitude = latitude;
    _customerLongitude = longitude;
    notifyListeners();
  }

  void setCustomerAccountDraft({String? email, String? password}) {
    if (email != null) _customerEmail = email;
    if (password != null) _customerPassword = password;
    notifyListeners();
  }

  void clearCustomerData() {
    _customerFirstName = null;
    _customerLastName = null;
    _customerGender = null;
    _customerPhone = null;
    _customerArea = null;
    _customerStreetName = null;
    _customerBuildingNumber = null;
    _customerZipCode = null;
    _customerLatitude = null;
    _customerLongitude = null;
    _customerEmail = null;
    _customerPassword = null;
    notifyListeners();
  }

  // Getters for Business
  String? get businessName => _businessName;
  String? get businessRegistrationNumber => _businessRegistrationNumber;
  String? get businessType => _businessType;
  String? get businessPhone => _businessPhone;
  TimeOfDay? get openingTime => _openingTime;
  TimeOfDay? get closingTime => _closingTime;
  String? get businessArea => _businessArea;
  String? get businessStreetName => _businessStreetName;
  String? get businessBuildingNumber => _businessBuildingNumber;
  double? get businessLatitude => _businessLatitude;
  double? get businessLongitude => _businessLongitude;
  Uint8List? get businessLogoBytes => _businessLogoBytes;
  String? get businessLogoMimeType => _businessLogoMimeType;
  String? get businessEmail => _businessEmail;
  String? get businessPassword => _businessPassword;

  // Setters for Business
  void setBusinessStep1(String businessName, String? registrationNumber, String businessType,
      String phone, TimeOfDay openingTime, TimeOfDay closingTime) {
    _businessName = businessName;
    _businessRegistrationNumber = registrationNumber;
    _businessType = businessType;
    _businessPhone = phone;
    _openingTime = openingTime;
    _closingTime = closingTime;
    notifyListeners();
  }

  void setBusinessLogo(Uint8List? bytes, String? mimeType) {
    _businessLogoBytes = bytes;
    _businessLogoMimeType = mimeType;
    notifyListeners();
  }

  void setBusinessStep2(String area, String streetName, String buildingNumber, {double? latitude, double? longitude}) {
    _businessArea = area;
    _businessStreetName = streetName;
    _businessBuildingNumber = buildingNumber;
    _businessLatitude = latitude;
    _businessLongitude = longitude;
    notifyListeners();
  }

  void setBusinessAccountDraft({String? email, String? password}) {
    if (email != null) _businessEmail = email;
    if (password != null) _businessPassword = password;
    notifyListeners();
  }

  void clearBusinessData() {
    _businessName = null;
    _businessRegistrationNumber = null;
    _businessType = null;
    _businessPhone = null;
    _openingTime = null;
    _closingTime = null;
    _businessArea = null;
    _businessStreetName = null;
    _businessBuildingNumber = null;
    _businessLatitude = null;
    _businessLongitude = null;
    _businessLogoBytes = null;
    _businessLogoMimeType = null;
    _businessEmail = null;
    _businessPassword = null;
    notifyListeners();
  }

  // Getters for Charity
  String? get charityOrganizationName => _charityOrganizationName;
  String? get charityRegistrationNumber => _charityRegistrationNumber;
  String? get charityPhone => _charityPhone;
  String? get charityArea => _charityArea;
  String? get charityStreetName => _charityStreetName;
  String? get charityBuildingNumber => _charityBuildingNumber;
  Uint8List? get charityLogoBytes => _charityLogoBytes;
  String? get charityLogoMimeType => _charityLogoMimeType;
  String? get charityEmail => _charityEmail;
  String? get charityPassword => _charityPassword;

  // Setters for Charity
  void setCharityStep1(String organizationName, String? registrationNumber, String phone) {
    _charityOrganizationName = organizationName;
    _charityRegistrationNumber = registrationNumber;
    _charityPhone = phone;
    notifyListeners();
  }

  void setCharityLogo(Uint8List? bytes, String? mimeType) {
    _charityLogoBytes = bytes;
    _charityLogoMimeType = mimeType;
    notifyListeners();
  }

  void setCharityStep2(String area, String streetName, String buildingNumber) {
    _charityArea = area;
    _charityStreetName = streetName;
    _charityBuildingNumber = buildingNumber;
    notifyListeners();
  }

  void setCharityAccountDraft({String? email, String? password}) {
    if (email != null) _charityEmail = email;
    if (password != null) _charityPassword = password;
    notifyListeners();
  }

  void clearCharityData() {
    _charityOrganizationName = null;
    _charityRegistrationNumber = null;
    _charityPhone = null;
    _charityArea = null;
    _charityStreetName = null;
    _charityBuildingNumber = null;
    _charityLogoBytes = null;
    _charityLogoMimeType = null;
    _charityEmail = null;
    _charityPassword = null;
    notifyListeners();
  }

  // Helper method to format time
  String formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  // Helper method to format phone number with country code
  String formatPhoneNumber(String phone) {
    // Remove any spaces and ensure it starts with country code
    final cleaned = phone.replaceAll(' ', '');
    if (cleaned.startsWith('+962')) {
      return cleaned;
    } else if (cleaned.startsWith('962')) {
      return '+$cleaned';
    } else {
      return '+962$cleaned';
    }
  }
}
