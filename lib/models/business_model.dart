class BusinessModel {
  final String businessName;   // required
  final String businessType;   // required
  final String openingTime;    // required, stored as "09:00 AM"
  final String closingTime;    // required, stored as "10:00 PM"
  final String area;           // required
  final String streetName;     // required
  final String buildingNumber; // required
  final String phoneNumber;    // required
  final String email;          // required
  final String password;       // required

  BusinessModel({
    required this.businessName,
    required this.businessType,
    required this.openingTime,
    required this.closingTime,
    required this.area,
    required this.streetName,
    required this.buildingNumber,
    required this.phoneNumber,
    required this.email,
    required this.password,
  });

  Map<String, dynamic> toMap() => {
    'businessName': businessName,
    'businessType': businessType,
    'openingTime': openingTime,
    'closingTime': closingTime,
    'area': area,
    'streetName': streetName,
    'buildingNumber': buildingNumber,
    'phoneNumber': phoneNumber,
    'email': email,
    'createdAt': DateTime.now().toIso8601String(),
    // TODO: Store hashed password, not plaintext
  };
}
