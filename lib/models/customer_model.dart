class CustomerModel {
  final String firstName;      // required
  final String lastName;       // required
  final String phoneNumber;    // required, stored WITHOUT +962 prefix
  final String email;          // required
  final String password;       // required (hash before storing — TODO)
  final String area;           // required
  final String streetName;     // required
  final String buildingNumber; // required
  final String? zipCode;       // optional
  final String? gender;        // optional

  CustomerModel({
    required this.firstName,
    required this.lastName,
    required this.phoneNumber,
    required this.email,
    required this.password,
    required this.area,
    required this.streetName,
    required this.buildingNumber,
    this.zipCode,
    this.gender,
  });

  Map<String, dynamic> toMap() => {
    'firstName': firstName,
    'lastName': lastName,
    'phoneNumber': phoneNumber,
    'email': email,
    'area': area,
    'streetName': streetName,
    'buildingNumber': buildingNumber,
    if (zipCode != null && zipCode!.isNotEmpty) 'zipCode': zipCode,
    if (gender != null && gender!.isNotEmpty) 'gender': gender,
    'createdAt': DateTime.now().toIso8601String(),
    // TODO: Store hashed password, not plaintext
  };
}
