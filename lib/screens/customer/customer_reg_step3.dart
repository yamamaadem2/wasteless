import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../widgets/progress_bar.dart';
import '../../widgets/custom_text_field.dart';
import '../../utils/validators.dart';
import '../../providers/auth_provider.dart';
import '../../providers/registration_provider.dart';
import '../../models/user.dart';

class CustomerRegStep3 extends StatefulWidget {
  const CustomerRegStep3({super.key});

  @override
  State<CustomerRegStep3> createState() => _CustomerRegStep3State();
}

class _CustomerRegStep3State extends State<CustomerRegStep3> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmPasswordFocus = FocusNode();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isLoading = false;
  String _passwordStrength = '';
  bool _restoredFromProvider = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_restoredFromProvider) {
        _emailFocus.requestFocus();
      }
    });
    // Listen to text changes to update button state
    _emailController.addListener(_updateButtonState);
    _passwordController.addListener(_updateButtonState);
    _confirmPasswordController.addListener(_updateButtonState);
    // Listen to focus changes to show/hide strength indicator
    _passwordFocus.addListener(_onPasswordFocusChange);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_restoredFromProvider) return;
    _restoredFromProvider = true;
    final reg = Provider.of<RegistrationProvider>(context, listen: false);
    if (reg.customerEmail != null) {
      _emailController.text = reg.customerEmail!;
    }
    if (reg.customerPassword != null) {
      _passwordController.text = reg.customerPassword!;
      _confirmPasswordController.text = reg.customerPassword!;
      _checkPasswordStrength(reg.customerPassword!);
    }
  }

  void _persistToProvider() {
    final reg = Provider.of<RegistrationProvider>(context, listen: false);
    reg.setCustomerAccountDraft(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );
  }

  void _handleBack() {
    _persistToProvider();
    if (Navigator.of(context).canPop()) {
      context.pop();
    } else {
      context.go('/register/customer/2');
    }
  }

  void _onPasswordFocusChange() {
    setState(() {
      // Trigger rebuild when focus changes
    });
  }

  @override
  void dispose() {
    _emailController.removeListener(_updateButtonState);
    _passwordController.removeListener(_updateButtonState);
    _confirmPasswordController.removeListener(_updateButtonState);
    _passwordFocus.removeListener(_onPasswordFocusChange);
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _confirmPasswordFocus.dispose();
    super.dispose();
  }

  void _updateButtonState() {
    setState(() {});
  }

  bool _isFormValid() {
    return _emailController.text.trim().isNotEmpty &&
        _passwordController.text.trim().isNotEmpty &&
        _confirmPasswordController.text.trim().isNotEmpty;
  }

  void _checkPasswordStrength(String password) {
    if (password.isEmpty) {
      setState(() {
        _passwordStrength = '';
      });
      _updateButtonState();
      return;
    }

    bool hasSpecialChar = RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(password);
    bool hasMinLength = password.length >= 8;

    setState(() {
      if (!hasMinLength) {
        _passwordStrength = 'weak';
      } else if (!hasSpecialChar) {
        _passwordStrength = 'medium';
      } else {
        _passwordStrength = 'strong';
      }
    });
    _updateButtonState();
  }

  Color _getPasswordStrengthColor() {
    switch (_passwordStrength) {
      case 'weak':
        return const Color(0xFFEF4444); // Red
      case 'medium':
        return const Color(0xFFF59E0B); // Orange
      case 'strong':
        return const Color(0xFF005F02); // Dark green
      default:
        return Colors.transparent;
    }
  }

  String _getPasswordStrengthLabel() {
    switch (_passwordStrength) {
      case 'weak':
        return 'Weak';
      case 'medium':
        return 'Medium';
      case 'strong':
        return 'Strong';
      default:
        return '';
    }
  }

  double _getPasswordStrengthWidth() {
    switch (_passwordStrength) {
      case 'weak':
        return 0.33;
      case 'medium':
        return 0.66;
      case 'strong':
        return 1.0;
      default:
        return 0.0;
    }
  }

  void _handleRegister() async {
    // Validate password strength before submission
    final password = _passwordController.text;
    final hasMinLength = password.length >= 8;
    final hasSpecialChar = RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(password);
    
    if (!hasMinLength || !hasSpecialChar) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Password must be at least 8 characters and contain a special character',
            style: GoogleFonts.roboto(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: Colors.white,
            ),
          ),
          backgroundColor: const Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 3),
        ),
      );
      return;
    }

    if (_formKey.currentState!.validate()) {
      _persistToProvider();
      setState(() {
        _isLoading = true;
      });

      final regProvider = Provider.of<RegistrationProvider>(context, listen: false);
      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      // Debug: Print RegistrationProvider state
      debugPrint('=== Registration Data Validation ===');
      debugPrint('Step 1 Data:');
      debugPrint('  First Name: ${regProvider.customerFirstName}');
      debugPrint('  Last Name: ${regProvider.customerLastName}');
      debugPrint('  Gender: ${regProvider.customerGender}');
      debugPrint('  Phone: ${regProvider.customerPhone}');
      debugPrint('Step 2 Data:');
      debugPrint('  Area: ${regProvider.customerArea}');
      debugPrint('  Street Name: ${regProvider.customerStreetName}');
      debugPrint('  Building Number: ${regProvider.customerBuildingNumber}');
      debugPrint('  Zip Code: ${regProvider.customerZipCode}');
      debugPrint('Step 3 Data:');
      debugPrint('  Email: ${_emailController.text.trim()}');
      debugPrint('===================================');

      // Validate that all required RegistrationProvider data is present
      final List<String> missingFields = [];
      
      if (regProvider.customerFirstName == null || regProvider.customerFirstName!.isEmpty) {
        missingFields.add('First Name');
      }
      if (regProvider.customerLastName == null || regProvider.customerLastName!.isEmpty) {
        missingFields.add('Last Name');
      }
      if (regProvider.customerGender == null || regProvider.customerGender!.isEmpty) {
        missingFields.add('Gender');
      }
      if (regProvider.customerPhone == null || regProvider.customerPhone!.isEmpty) {
        missingFields.add('Phone Number');
      }
      if (regProvider.customerArea == null || regProvider.customerArea!.isEmpty) {
        missingFields.add('Area');
      }
      if (regProvider.customerStreetName == null || regProvider.customerStreetName!.isEmpty) {
        missingFields.add('Street Name');
      }
      if (regProvider.customerBuildingNumber == null || regProvider.customerBuildingNumber!.isEmpty) {
        missingFields.add('Building Number');
      }

      if (missingFields.isNotEmpty) {
        debugPrint('ERROR: Missing required fields: ${missingFields.join(", ")}');
        debugPrint('Please complete steps 1 and 2 before proceeding.');
        
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
          
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Missing required information: ${missingFields.join(", ")}. Please go back and complete steps 1 and 2.',
                style: GoogleFonts.roboto(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: Colors.white,
                ),
              ),
              backgroundColor: const Color(0xFFEF4444),
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.all(16),
              duration: const Duration(seconds: 5),
            ),
          );
        }
        return;
      }

      // Get data from RegistrationProvider (now safe to use ! operator)
      final firstName = regProvider.customerFirstName!;
      final lastName = regProvider.customerLastName!;
      final gender = regProvider.customerGender!;
      final phoneNumber = regProvider.formatPhoneNumber(regProvider.customerPhone!);
      final area = regProvider.customerArea!;
      final streetName = regProvider.customerStreetName!;
      final buildingNumber = regProvider.customerBuildingNumber!;
      final zipCode = regProvider.customerZipCode;

      debugPrint('=== Starting Registration ===');
      debugPrint('Email: ${_emailController.text.trim()}');
      debugPrint('Name: $firstName $lastName');
      debugPrint('Phone: $phoneNumber');
      debugPrint('Address: $area, $streetName, $buildingNumber');

      try {
        final result = await authProvider.registerCustomer(
          email: _emailController.text.trim(),
          password: _passwordController.text,
          firstName: firstName,
          lastName: lastName,
          gender: gender,
          phoneNumber: phoneNumber,
          area: area,
          streetName: streetName,
          buildingNumber: buildingNumber,
          zipCode: zipCode,
          latitude: regProvider.customerLatitude,
          longitude: regProvider.customerLongitude,
        );

        debugPrint('=== Registration Result ===');
        debugPrint('Success: ${result['success']}');
        if (result['error'] != null) {
          debugPrint('Error: ${result['error']}');
        }
        debugPrint('========================');

        if (mounted) {
          setState(() {
            _isLoading = false;
          });

          if (result['success'] == true) {
            debugPrint('Registration successful! Navigating to customer home...');
            // Clear registration data
            regProvider.clearCustomerData();
            // Navigate to customer home
            context.go('/customer/home');
          } else {
            // Show detailed error message
            final errorMessage = result['error'] ?? 'An error occurred. Please try again.';
            debugPrint('Registration failed: $errorMessage');
            
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  errorMessage,
                  style: GoogleFonts.roboto(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: Colors.white,
                  ),
                ),
                backgroundColor: const Color(0xFFEF4444),
                behavior: SnackBarBehavior.floating,
                margin: const EdgeInsets.all(16),
                duration: const Duration(seconds: 5),
              ),
            );
          }
        }
      } catch (e, stackTrace) {
        debugPrint('=== Registration Exception ===');
        debugPrint('Error: $e');
        debugPrint('Stack Trace: $stackTrace');
        debugPrint('===========================');
        
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
          
          String errorMessage = 'An unexpected error occurred. Please try again.';
          
          // Provide more specific error messages based on exception type
          if (e.toString().contains('permission-denied') || e.toString().contains('PERMISSION_DENIED')) {
            errorMessage = 'Permission denied. Please check Firestore security rules or contact support.';
          } else if (e.toString().contains('network') || e.toString().contains('Network')) {
            errorMessage = 'Network error. Please check your internet connection and try again.';
          } else if (e.toString().contains('unavailable') || e.toString().contains('UNAVAILABLE')) {
            errorMessage = 'Service unavailable. Please try again later.';
          }
          
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                errorMessage,
                style: GoogleFonts.roboto(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: Colors.white,
                ),
              ),
              backgroundColor: const Color(0xFFEF4444),
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.all(16),
              duration: const Duration(seconds: 5),
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const darkGray = Color(0xFF1F2937);
    const mediumGray = Color(0xFF6B7280);
    const greenColor = Color(0xFF519A66);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: darkGray),
          onPressed: _isLoading ? null : _handleBack,
        ),
      ),
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.disabled,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(
              24,
              16,
              24,
              24 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                        const ProgressBar(currentStep: 3, totalSteps: 3),
                        const SizedBox(height: 32),
                        Text(
                          'Account',
                          style: GoogleFonts.roboto(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: darkGray,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Create your account credentials',
                          style: GoogleFonts.roboto(
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                            color: mediumGray,
                          ),
                        ),
                        const SizedBox(height: 24),
                        // Email
                        CustomTextField(
                          hint: 'Email',
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          autofocus: true,
                          focusNode: _emailFocus,
                          textInputAction: TextInputAction.next,
                          onSubmitted: () => _passwordFocus.requestFocus(),
                          validator: Validators.validateEmail,
                        ),
                        const SizedBox(height: 16),
                        // Password
                        CustomTextField(
                          hint: 'Password',
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          focusNode: _passwordFocus,
                          textInputAction: TextInputAction.next,
                          onSubmitted: () => _confirmPasswordFocus.requestFocus(),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              color: const Color(0xFF6B7280),
                            ),
                            onPressed: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                          ),
                          onChanged: _checkPasswordStrength,
                          validator: Validators.validatePassword,
                        ),
                        // Password strength indicator
                        if (_passwordFocus.hasFocus || _passwordController.text.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            height: 4,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE5E7EB),
                              borderRadius: BorderRadius.circular(2),
                            ),
                            child: FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: _getPasswordStrengthWidth(),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                decoration: BoxDecoration(
                                  color: _getPasswordStrengthColor(),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ),
                          ),
                          if (_passwordStrength.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 200),
                              style: GoogleFonts.roboto(
                                fontSize: 12,
                                fontWeight: FontWeight.w400,
                                color: _getPasswordStrengthColor(),
                              ),
                              child: Text(
                                _getPasswordStrengthLabel(),
                              ),
                            ),
                          ],
                        ],
                        const SizedBox(height: 16),
                        // Confirm Password
                        CustomTextField(
                          hint: 'Confirm Password',
                          controller: _confirmPasswordController,
                          obscureText: _obscureConfirmPassword,
                          focusNode: _confirmPasswordFocus,
                          textInputAction: TextInputAction.done,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscureConfirmPassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              color: const Color(0xFF6B7280),
                            ),
                            onPressed: () {
                              setState(() {
                                _obscureConfirmPassword = !_obscureConfirmPassword;
                              });
                            },
                          ),
                          validator: (value) => Validators.validateConfirmPassword(
                            value,
                            _passwordController.text,
                          ),
                        ),
                        const SizedBox(height: 32),
                        // Register button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _isFormValid() && !_isLoading ? _handleRegister : null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: greenColor,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: greenColor.withValues(alpha: 0.5),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 0,
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                    ),
                                  )
                                : Text(
                                    'Register',
                                    style: GoogleFonts.roboto(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.white,
                                    ),
                                  ),
                          ),
                        ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
