class CharityModel {
  final String organizationName;   // required
  final String? registrationNumber; // optional
  final String area;               // required
  final String streetName;         // required
  final String buildingNumber;     // required
  final String phoneNumber;        // required
  final String email;              // required
  final String password;           // required

  CharityModel({
    required this.organizationName,
    this.registrationNumber,
    required this.area,
    required this.streetName,
    required this.buildingNumber,
    required this.phoneNumber,
    required this.email,
    required this.password,
  });

  Map<String, dynamic> toMap() => {
    'organizationName': organizationName,
    if (registrationNumber != null && registrationNumber!.isNotEmpty) 'registrationNumber': registrationNumber,
    'area': area,
    'streetName': streetName,
    'buildingNumber': buildingNumber,
    'phoneNumber': phoneNumber,
    'email': email,
    'createdAt': DateTime.now().toIso8601String(),
    // TODO: Store hashed password, not plaintext
  };
}
