import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import '../services/geocoding_service.dart';
import '../services/image_upload_service.dart';

class AuthProvider extends ChangeNotifier {
  User? _currentUser;
  UserRole? _currentRole;
  final firebase_auth.FirebaseAuth _auth = firebase_auth.FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  UserRole? get currentRole => _currentRole;
  String? get currentUserId => _auth.currentUser?.uid;

  AuthProvider() {
    // Listen to auth state changes
    _auth.authStateChanges().listen((firebase_auth.User? firebaseUser) {
      if (firebaseUser != null) {
        _loadUserRole(firebaseUser.uid);
      } else {
        _currentUser = null;
        _currentRole = null;
        notifyListeners();
      }
    });
  }

  /// Load user role from Firestore
  Future<void> _loadUserRole(String uid) async {
    try {
      // Check customers collection first
      final customerDoc = await _firestore.collection('customers').doc(uid).get();
      if (customerDoc.exists) {
        final data = customerDoc.data()!;
        _currentRole = UserRole.customer;
        _currentUser = User(
          id: uid,
          name: '${data['firstName']} ${data['lastName']}',
          email: data['email'] ?? '',
          phone: data['phoneNumber'] ?? '',
          role: UserRole.customer,
          area: data['address']?['area'],
          street: data['address']?['streetName'],
          building: data['address']?['buildingNumber'],
        );
        await _saveUserSession(uid, 'customer');
        notifyListeners();
        return;
      }

      // Check users collection (for backward compatibility)
      final userDoc = await _firestore.collection('users').doc(uid).get();
      if (userDoc.exists) {
        final data = userDoc.data()!;
        _currentRole = UserRole.customer;
        _currentUser = User(
          id: uid,
          name: '${data['firstName']} ${data['lastName']}',
          email: data['email'] ?? '',
          phone: data['phoneNumber'] ?? '',
          role: UserRole.customer,
          area: data['address']?['area'],
          street: data['address']?['streetName'],
          building: data['address']?['buildingNumber'],
        );
        await _saveUserSession(uid, 'customer');
        notifyListeners();
        return;
      }

      // Check businesses collection
      final businessDoc = await _firestore.collection('businesses').doc(uid).get();
      if (businessDoc.exists) {
        final data = businessDoc.data()!;
        _currentRole = UserRole.business;
        _currentUser = User(
          id: uid,
          name: data['businessName'] ?? '',
          email: data['email'] ?? '',
          phone: data['phoneNumber'] ?? '',
          role: UserRole.business,
          businessName: data['businessName'],
          businessType: data['businessType'],
          area: data['address']?['area'],
          street: data['address']?['streetName'],
          building: data['address']?['buildingNumber'],
          registrationNumber: data['registrationNumber'],
          logoUrl: data['logoUrl'] as String?,
        );
        await _saveUserSession(uid, 'business');
        notifyListeners();
        return;
      }

      // Check charities collection
      final charityDoc = await _firestore.collection('charities').doc(uid).get();
      if (charityDoc.exists) {
        final data = charityDoc.data()!;
        _currentRole = UserRole.charity;
        _currentUser = User(
          id: uid,
          name: data['organizationName'] ?? '',
          email: data['email'] ?? '',
          phone: data['phoneNumber'] ?? '',
          role: UserRole.charity,
          organizationName: data['organizationName'],
          registrationNumber: data['registrationNumber'],
          area: data['address']?['area'],
          street: data['address']?['streetName'],
          building: data['address']?['buildingNumber'],
          logoUrl: data['logoUrl'] as String?,
        );
        await _saveUserSession(uid, 'charity');
        notifyListeners();
        return;
      }
    } catch (e) {
      debugPrint('Error loading user role: $e');
    }
  }

  /// Save user session to SharedPreferences
  Future<void> _saveUserSession(String uid, String role) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_uid', uid);
      await prefs.setString('user_role', role);
    } catch (e) {
      debugPrint('Error saving user session: $e');
    }
  }

  /// Load user session from SharedPreferences
  Future<void> loadUserSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final uid = prefs.getString('user_uid');
      final role = prefs.getString('user_role');

      if (uid != null && role != null) {
        await _loadUserRole(uid);
      }
    } catch (e) {
      debugPrint('Error loading user session: $e');
    }
  }

  /// Login with email and password
  Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      if (userCredential.user != null) {
        await _loadUserRole(userCredential.user!.uid);
        return {'success': true};
      }

      return {'success': false, 'error': 'Login failed'};
    } on firebase_auth.FirebaseAuthException catch (e) {
      debugPrint('=== FIREBASE AUTH ERROR ===');
      debugPrint('Error Code: ${e.code}');
      debugPrint('Error Message: ${e.message}');
      debugPrint('Email attempted: ${email.trim()}');
      debugPrint('========================');
      
      final errorMessage = _getErrorMessage(e.code, firebaseMessage: e.message);
      debugPrint('Mapped to user message: $errorMessage');

      final still = _auth.currentUser;
      return {
        'success': false,
        'error': errorMessage,
        if (still != null) 'previousSessionActive': true,
        if (still != null && (still.email?.isNotEmpty ?? false))
          'sessionEmail': still.email,
      };
    } on FirebaseException catch (e) {
      // Rare: auth failures sometimes surface as FirebaseException (not FirebaseAuthException)
      if (e.plugin == 'firebase_auth') {
        debugPrint('=== FIREBASE AUTH (FirebaseException) ===');
        debugPrint('Code: ${e.code}, Message: ${e.message}');
        return {
          'success': false,
          'error': _getErrorMessage(e.code, firebaseMessage: e.message),
        };
      }
      debugPrint('=== FIREBASE ERROR (login, non-auth plugin) ===');
      debugPrint('Plugin: ${e.plugin}, Code: ${e.code}, Message: ${e.message}');
      return {
        'success': false,
        'error': kDebugMode
            ? 'An error occurred. Please try again. (${e.plugin}/${e.code})'
            : 'An error occurred. Please try again.',
      };
    } on PlatformException catch (e) {
      debugPrint('=== PLATFORM EXCEPTION (login) ===');
      debugPrint('Code: ${e.code}, Message: ${e.message}, Details: ${e.details}');
      return {
        'success': false,
        'error': kDebugMode
            ? 'An error occurred. Please try again. (${e.code})'
            : 'An error occurred. Please try again.',
      };
    } catch (e, stackTrace) {
      debugPrint('=== UNEXPECTED LOGIN ERROR ===');
      debugPrint('Error: $e');
      debugPrint('Type: ${e.runtimeType}');
      debugPrint('Stack: $stackTrace');
      debugPrint('=============================');
      return {
        'success': false,
        'error': kDebugMode
            ? 'An error occurred. Please try again. (${e.runtimeType})'
            : 'An error occurred. Please try again.',
      };
    }
  }

  /// Send password reset email
  Future<Map<String, dynamic>> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return {'success': true};
    } on firebase_auth.FirebaseAuthException catch (e) {
      return {'success': false, 'error': _getPasswordResetErrorMessage(e.code)};
    } catch (e) {
      return {'success': false, 'error': 'An error occurred. Please try again.'};
    }
  }

  /// Get user-friendly error message for password reset
  String _getPasswordResetErrorMessage(String code) {
    switch (code) {
      case 'user-not-found':
        return 'No account found with this email';
      case 'invalid-email':
        return 'Please enter a valid email address';
      case 'too-many-requests':
        return 'Too many requests. Please try again later';
      case 'network-request-failed':
        return 'Please check your internet connection';
      default:
        return 'An error occurred. Please try again.';
    }
  }

  /// Strips platform-specific prefixes so switch cases match (e.g. `firebase_auth/wrong-password`).
  String _normalizeAuthErrorCode(String code) {
    var c = code.toLowerCase().trim();
    const prefixes = ['firebaseauth/', 'firebase_auth/', 'auth/'];
    var changed = true;
    while (changed) {
      changed = false;
      for (final p in prefixes) {
        if (c.startsWith(p)) {
          c = c.substring(p.length);
          changed = true;
        }
      }
    }
    return c;
  }

  /// Get user-friendly error message from Firebase error code (for login).
  /// [firebaseMessage] is the SDK's optional detail (useful when [code] is `unknown`).
  String _getErrorMessage(String code, {String? firebaseMessage}) {
    final normalizedCode = _normalizeAuthErrorCode(code);
    debugPrint('Normalized error code: $normalizedCode (original: $code)');
    if (firebaseMessage != null && firebaseMessage.trim().isNotEmpty) {
      debugPrint('Firebase message: ${firebaseMessage.trim()}');
    }

    switch (normalizedCode) {
      // Authentication errors - all show same message for security
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
      case 'invalid-login-credentials':
      case 'invalid-email':
        return 'Invalid email or password';
      
      case 'user-disabled':
        return 'This account has been disabled';
      
      case 'too-many-requests':
        return 'Too many login attempts. Please try again later';
      
      case 'network-request-failed':
        return 'Please check your internet connection';

      // Sign-in method disabled in Firebase Console (Authentication → Sign-in method)
      case 'operation-not-allowed':
        return 'Email sign-in is not enabled for this app. Ask the developer to enable it in Firebase.';

      // Often Play Services, device clock, or transient Firebase issues on Android
      case 'internal-error':
        return 'Something went wrong with sign-in services on this device. Update Google Play services, check the device date and time, and try again.';

      case 'invalid-api-key':
        return 'App configuration error (invalid API key). Reinstall the app or contact support.';

      // Android: add the app’s SHA-1 in Firebase Console → Project settings → Your apps
      case 'app-not-authorized':
        return 'This Android build is not authorized for Firebase. Add your debug/release SHA-1 fingerprint in the Firebase console for this package.';

      case 'channel-error':
        return 'Could not reach authentication services. Check your connection and try again.';

      case 'account-exists-with-different-credential':
        return 'This email is linked to a different sign-in method. Try the method you used when you registered.';

      case 'missing-email':
        return 'Please enter your email address';

      // Android sometimes surfaces an unmapped native failure as `unknown`.
      case 'unknown':
      case 'undefined':
        return _messageForUnknownAuthFailure(firebaseMessage);

      default:
        debugPrint('Unhandled login error code: $code (normalized: $normalizedCode)');
        if (kDebugMode) {
          final extra = firebaseMessage != null && firebaseMessage.trim().isNotEmpty
              ? ' — ${firebaseMessage.trim()}'
              : '';
          return 'An error occurred. Please try again. ($normalizedCode)$extra';
        }
        return 'An error occurred. Please try again';
    }
  }

  /// Copy for Firebase `unknown` / vague auth failures (often Play Services or connectivity).
  String _messageForUnknownAuthFailure(String? firebaseMessage) {
    const baseline =
        'Sign-in could not finish. Update Google Play services, set the device date and time to automatic, try Wi-Fi or mobile data, then try again.';
    if (kDebugMode && firebaseMessage != null && firebaseMessage.trim().isNotEmpty) {
      return '$baseline\n\nDetail: ${firebaseMessage.trim()}';
    }
    return baseline;
  }

  /// Register customer
  Future<Map<String, dynamic>> registerCustomer({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String gender,
    required String phoneNumber,
    required String area,
    required String streetName,
    required String buildingNumber,
    String? zipCode,
    double? latitude,
    double? longitude,
  }) async {
    try {
      // Step 1: Create Firebase Auth account
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final uid = userCredential.user!.uid;

      // Step 2: Create Firestore document
      debugPrint('Registering customer to customers collection: $uid');
      final addressMap = await _customerAddressForFirestore(
        area: area,
        streetName: streetName,
        buildingNumber: buildingNumber,
        zipCode: zipCode,
      );
      if (latitude != null && longitude != null) {
        addressMap['latitude'] = latitude;
        addressMap['longitude'] = longitude;
      }
      
      await _firestore.collection('customers').doc(uid).set({
        'uid': uid,
        'email': email.trim(),
        'role': 'customer',
        'firstName': firstName,
        'lastName': lastName,
        'gender': gender,
        'phoneNumber': phoneNumber.startsWith('+962') ? phoneNumber : '+962$phoneNumber',
        'address': addressMap,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      debugPrint('Customer registered successfully in customers collection');

      // Step 3: Load user role
      await _loadUserRole(uid);

      return {'success': true};
    } on firebase_auth.FirebaseAuthException catch (e) {
      debugPrint('Firebase Auth error during customer registration: ${e.code} - ${e.message}');
      return {'success': false, 'error': _getRegistrationErrorMessage(e.code)};
    } on FirebaseException catch (e) {
      debugPrint('Firestore error during customer registration: ${e.code} - ${e.message}');
      return {'success': false, 'error': _getFirestoreErrorMessage(e.code)};
    } catch (e, stackTrace) {
      debugPrint('Unexpected customer registration error: $e');
      debugPrint('Stack trace: $stackTrace');
      return {'success': false, 'error': 'An unexpected error occurred. Please try again.'};
    }
  }

  /// Register business
  Future<Map<String, dynamic>> registerBusiness({
    required String email,
    required String password,
    required String businessName,
    String? registrationNumber,
    required String businessType,
    required String phoneNumber,
    required String openingTime,
    required String closingTime,
    required String area,
    required String streetName,
    required String buildingNumber,
    double? latitude,
    double? longitude,
    Uint8List? logoBytes,
    String? logoMimeType,
  }) async {
    try {
      // Step 1: Create Firebase Auth account
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final uid = userCredential.user!.uid;

      // Step 2: Create Firestore document
      debugPrint('Registering business to businesses collection: $uid');
      final addressMap = await _businessAddressForFirestore(
        area: area,
        streetName: streetName,
        buildingNumber: buildingNumber,
      );
      // Map pin from registration overrides geocoded coordinates.
      if (latitude != null && longitude != null) {
        addressMap['latitude'] = latitude;
        addressMap['longitude'] = longitude;
      }
      
      await _firestore.collection('businesses').doc(uid).set({
        'uid': uid,
        'email': email.trim(),
        'role': 'business',
        'businessName': businessName,
        'registrationNumber': registrationNumber,
        'businessType': businessType,
        'phoneNumber': phoneNumber.startsWith('+962') ? phoneNumber : '+962$phoneNumber',
        'operatingHours': {
          'openingTime': openingTime,
          'closingTime': closingTime,
        },
        'address': addressMap,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      debugPrint('Business registered successfully in businesses collection');

      if (logoBytes != null && logoBytes.isNotEmpty) {
        try {
          final logoUrl = await ImageUploadService.uploadOrganizationLogo(
            collection: 'businesses',
            uid: uid,
            bytes: logoBytes,
            mimeType: logoMimeType ?? 'image/jpeg',
          );
          await _firestore.collection('businesses').doc(uid).update({
            'logoUrl': logoUrl,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        } catch (e) {
          debugPrint('Business logo upload failed (registration continues): $e');
        }
      }

      // Step 3: Load user role
      await _loadUserRole(uid);

      return {'success': true};
    } on firebase_auth.FirebaseAuthException catch (e) {
      return {'success': false, 'error': _getRegistrationErrorMessage(e.code)};
    } catch (e) {
      debugPrint('Registration error: $e');
      return {'success': false, 'error': 'An error occurred. Please try again.'};
    }
  }

  /// Register charity
  Future<Map<String, dynamic>> registerCharity({
    required String email,
    required String password,
    required String organizationName,
    String? registrationNumber,
    required String phoneNumber,
    required String area,
    required String streetName,
    required String buildingNumber,
    Uint8List? logoBytes,
    String? logoMimeType,
  }) async {
    try {
      // Step 1: Create Firebase Auth account
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final uid = userCredential.user!.uid;

      // Step 2: Create Firestore document
      debugPrint('Registering charity to charities collection: $uid');
      await _firestore.collection('charities').doc(uid).set({
        'uid': uid,
        'email': email.trim(),
        'role': 'charity',
        'organizationName': organizationName,
        'registrationNumber': registrationNumber,
        'phoneNumber': phoneNumber.startsWith('+962') ? phoneNumber : '+962$phoneNumber',
        'address': {
          'area': area,
          'streetName': streetName,
          'buildingNumber': buildingNumber,
        },
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      debugPrint('Charity registered successfully in charities collection');

      if (logoBytes != null && logoBytes.isNotEmpty) {
        try {
          final logoUrl = await ImageUploadService.uploadOrganizationLogo(
            collection: 'charities',
            uid: uid,
            bytes: logoBytes,
            mimeType: logoMimeType ?? 'image/jpeg',
          );
          await _firestore.collection('charities').doc(uid).update({
            'logoUrl': logoUrl,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        } catch (e) {
          debugPrint('Charity logo upload failed (registration continues): $e');
        }
      }

      // Step 3: Load user role
      await _loadUserRole(uid);

      return {'success': true};
    } on firebase_auth.FirebaseAuthException catch (e) {
      return {'success': false, 'error': _getRegistrationErrorMessage(e.code)};
    } catch (e) {
      debugPrint('Registration error: $e');
      return {'success': false, 'error': 'An error occurred. Please try again.'};
    }
  }

  /// Get user-friendly error message for registration
  String _getRegistrationErrorMessage(String code) {
    // Handle different error code formats
    final normalizedCode = code.toLowerCase().trim();
    
    switch (normalizedCode) {
      case 'email-already-in-use':
      case 'firebaseauth/email-already-in-use':
        return 'This email is already registered. Please login instead';
      
      case 'invalid-email':
      case 'firebaseauth/invalid-email':
        return 'Please enter a valid email address';
      
      case 'weak-password':
      case 'firebaseauth/weak-password':
        return 'Password must be at least 8 characters with one special character';
      
      case 'network-request-failed':
      case 'firebaseauth/network-request-failed':
        return 'Please check your internet connection';
      
      default:
        debugPrint('Unhandled registration error code: $code');
        return 'Registration failed. Please try again';
    }
  }

  /// Get user-friendly error message for Firestore errors
  String _getFirestoreErrorMessage(String code) {
    switch (code) {
      case 'permission-denied':
        return 'Permission denied. Please check Firestore security rules or contact support.';
      case 'unavailable':
        return 'Service unavailable. Please try again later.';
      case 'deadline-exceeded':
        return 'Request timed out. Please check your internet connection and try again.';
      case 'unauthenticated':
        return 'Authentication failed. Please try again.';
      case 'failed-precondition':
        return 'Operation failed due to a precondition. Please try again.';
      default:
        return 'Database error occurred. Please try again or contact support.';
    }
  }

  /// Update customer profile fields in Firestore and local state
  Future<Map<String, dynamic>> updateCustomerProfile({
    required String firstName,
    required String lastName,
    required String phoneNumber,
    required String area,
    required String streetName,
    required String buildingNumber,
  }) async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) return {'success': false, 'error': 'Not authenticated'};

      // Try customers collection first, then fall back to users
      final customerDoc = await _firestore.collection('customers').doc(uid).get();
      final collection = customerDoc.exists ? 'customers' : 'users';

      await _firestore.collection(collection).doc(uid).update({
        'firstName': firstName,
        'lastName': lastName,
        'phoneNumber': phoneNumber.startsWith('+962') ? phoneNumber : '+962$phoneNumber',
        'address': {
          'area': area,
          'streetName': streetName,
          'buildingNumber': buildingNumber,
        },
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await _loadUserRole(uid);
      return {'success': true};
    } catch (e) {
      debugPrint('Error updating customer profile: $e');
      return {'success': false, 'error': 'Failed to update profile. Please try again.'};
    }
  }

  /// Update business profile fields in Firestore and local state
  Future<Map<String, dynamic>> updateBusinessProfile({
    required String businessName,
    required String phoneNumber,
    required String area,
    required String streetName,
    required String buildingNumber,
  }) async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) return {'success': false, 'error': 'Not authenticated'};

      final addressMap = await _businessAddressForFirestore(
        area: area,
        streetName: streetName,
        buildingNumber: buildingNumber,
      );
      await _firestore.collection('businesses').doc(uid).update({
        'businessName': businessName,
        'phoneNumber': phoneNumber.startsWith('+962') ? phoneNumber : '+962$phoneNumber',
        'address': addressMap,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Refresh local user state
      await _loadUserRole(uid);
      return {'success': true};
    } catch (e) {
      debugPrint('Error updating business profile: $e');
      return {'success': false, 'error': 'Failed to update profile. Please try again.'};
    }
  }

  /// Upload and save business logo URL in Firestore.
  Future<Map<String, dynamic>> updateBusinessLogo({
    required Uint8List bytes,
    required String mimeType,
  }) async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) return {'success': false, 'error': 'Not authenticated'};

      final logoUrl = await ImageUploadService.uploadOrganizationLogo(
        collection: 'businesses',
        uid: uid,
        bytes: bytes,
        mimeType: mimeType,
      );
      await _firestore.collection('businesses').doc(uid).update({
        'logoUrl': logoUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await _loadUserRole(uid);
      return {'success': true};
    } catch (e) {
      debugPrint('Error updating business logo: $e');
      final message = e is Exception ? e.toString().replaceFirst('Exception: ', '') : null;
      return {
        'success': false,
        'error': message ?? 'Failed to update logo. Please try again.',
      };
    }
  }

  /// Update charity profile fields in Firestore and local state
  Future<Map<String, dynamic>> updateCharityProfile({
    required String organizationName,
    required String phoneNumber,
    required String area,
    required String streetName,
    required String buildingNumber,
  }) async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) return {'success': false, 'error': 'Not authenticated'};

      await _firestore.collection('charities').doc(uid).update({
        'organizationName': organizationName,
        'phoneNumber': phoneNumber.startsWith('+962') ? phoneNumber : '+962$phoneNumber',
        'address': {
          'area': area,
          'streetName': streetName,
          'buildingNumber': buildingNumber,
        },
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await _loadUserRole(uid);
      return {'success': true};
    } catch (e) {
      debugPrint('Error updating charity profile: $e');
      return {'success': false, 'error': 'Failed to update profile. Please try again.'};
    }
  }

  /// Change password — requires re-authentication with current password
  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final firebaseUser = _auth.currentUser;
      if (firebaseUser == null || firebaseUser.email == null) {
        return {'success': false, 'error': 'Not authenticated'};
      }

      // Re-authenticate first
      final credential = firebase_auth.EmailAuthProvider.credential(
        email: firebaseUser.email!,
        password: currentPassword,
      );
      await firebaseUser.reauthenticateWithCredential(credential);

      // Now update password
      await firebaseUser.updatePassword(newPassword);
      return {'success': true};
    } on firebase_auth.FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'wrong-password':
        case 'invalid-credential':
          return {'success': false, 'error': 'Current password is incorrect'};
        case 'weak-password':
          return {'success': false, 'error': 'New password must be at least 6 characters'};
        case 'requires-recent-login':
          return {'success': false, 'error': 'Please log out and log back in, then try again'};
        default:
          return {'success': false, 'error': 'Failed to change password. Please try again.'};
      }
    } catch (e) {
      debugPrint('Error changing password: $e');
      return {'success': false, 'error': 'An error occurred. Please try again.'};
    }
  }

  /// Logout
  Future<void> logout() async {
    try {
      await _auth.signOut();
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('user_uid');
      await prefs.remove('user_role');
      _currentUser = null;
      _currentRole = null;
      notifyListeners();
    } catch (e) {
      debugPrint('Logout error: $e');
    }
  }

  /// Set user (for backward compatibility)
  void setUser(User user) {
    _currentUser = user;
    _currentRole = user.role;
    notifyListeners();
  }

  /// [address] map for Firestore including optional [latitude] / [longitude]
  /// when [GeocodingService] succeeds (requires `GOOGLE_MAPS_API_KEY`).
  Future<Map<String, dynamic>> _businessAddressForFirestore({
    required String area,
    required String streetName,
    required String buildingNumber,
  }) async {
    final coords = await GeocodingService.geocodeJordanAddress(
      area: area,
      streetName: streetName,
      buildingNumber: buildingNumber,
    );
    final map = <String, dynamic>{
      'area': area,
      'streetName': streetName,
      'buildingNumber': buildingNumber,
    };
    if (coords != null) {
      map['latitude'] = coords.latitude;
      map['longitude'] = coords.longitude;
    }
    return map;
  }

  Future<Map<String, dynamic>> _customerAddressForFirestore({
    required String area,
    required String streetName,
    required String buildingNumber,
    String? zipCode,
  }) async {
    final coords = await GeocodingService.geocodeJordanAddress(
      area: area,
      streetName: streetName,
      buildingNumber: buildingNumber,
    ) ??
        (area.isNotEmpty
            ? await GeocodingService.geocodeJordanArea(area: area)
            : null);
    final map = <String, dynamic>{
      'area': area,
      'streetName': streetName,
      'buildingNumber': buildingNumber,
      if (zipCode != null) 'zipCode': zipCode,
    };
    if (coords != null) {
      map['latitude'] = coords.latitude;
      map['longitude'] = coords.longitude;
    }
    return map;
  }
}
