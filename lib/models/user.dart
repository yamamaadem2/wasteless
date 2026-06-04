enum UserRole { business, customer, charity }

class User {
  final String id;
  final String name;
  final String email;
  final String phone;
  final UserRole role;
  final String? area;
  final String? street;
  final String? building;
  final String? businessName;
  final String? businessType;
  final String? organizationName;
  final String? registrationNumber;
  final String? logoUrl;

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    this.area,
    this.street,
    this.building,
    this.businessName,
    this.businessType,
    this.organizationName,
    this.registrationNumber,
    this.logoUrl,
  });
}
