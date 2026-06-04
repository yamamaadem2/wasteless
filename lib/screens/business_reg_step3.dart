import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../widgets/progress_bar.dart';
import '../widgets/custom_text_field.dart';
import '../utils/validators.dart';
import '../providers/auth_provider.dart';
import '../providers/registration_provider.dart';
class BusinessRegStep3 extends StatefulWidget {
  const BusinessRegStep3({super.key});

  @override
  State<BusinessRegStep3> createState() => _BusinessRegStep3State();
}

class _BusinessRegStep3State extends State<BusinessRegStep3> {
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
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_restoredFromProvider) return;
    _restoredFromProvider = true;
    final reg = Provider.of<RegistrationProvider>(context, listen: false);
    if (reg.businessEmail != null) {
      _emailController.text = reg.businessEmail!;
    }
    if (reg.businessPassword != null) {
      _passwordController.text = reg.businessPassword!;
      _confirmPasswordController.text = reg.businessPassword!;
      _checkPasswordStrength(reg.businessPassword!);
    }
  }

  void _persistToProvider() {
    final reg = Provider.of<RegistrationProvider>(context, listen: false);
    reg.setBusinessAccountDraft(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );
  }

  void _handleBack() {
    _persistToProvider();
    if (Navigator.of(context).canPop()) {
      context.pop();
    } else {
      context.go('/register/business/2');
    }
  }

  @override
  void dispose() {
    _emailController.removeListener(_updateButtonState);
    _passwordController.removeListener(_updateButtonState);
    _confirmPasswordController.removeListener(_updateButtonState);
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
        return const Color(0xFF519A66); // Primary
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

  bool _isFormValid() {
    return _emailController.text.trim().isNotEmpty &&
        _passwordController.text.trim().isNotEmpty &&
        _confirmPasswordController.text.trim().isNotEmpty;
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

      // Get data from RegistrationProvider
      final businessName = regProvider.businessName!;
      final registrationNumber = regProvider.businessRegistrationNumber;
      final businessType = regProvider.businessType!;
      final phoneNumber = regProvider.formatPhoneNumber(regProvider.businessPhone!);
      final openingTime = regProvider.formatTime(regProvider.openingTime!);
      final closingTime = regProvider.formatTime(regProvider.closingTime!);
      final area = regProvider.businessArea!;
      final streetName = regProvider.businessStreetName!;
      final buildingNumber = regProvider.businessBuildingNumber!;

      final result = await authProvider.registerBusiness(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        businessName: businessName,
        registrationNumber: registrationNumber,
        businessType: businessType,
        phoneNumber: phoneNumber,
        openingTime: openingTime,
        closingTime: closingTime,
        area: area,
        streetName: streetName,
        buildingNumber: buildingNumber,
        latitude: regProvider.businessLatitude,
        longitude: regProvider.businessLongitude,
        logoBytes: regProvider.businessLogoBytes,
        logoMimeType: regProvider.businessLogoMimeType,
      );

      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        if (result['success'] == true) {
          // Menu items step (required) before home
          context.go('/register/business/4');
        } else {
          // Show error
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                result['error'] ?? 'An error occurred. Please try again.',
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
      body: SafeArea(
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.disabled,
          child: Column(
            children: [
              const SizedBox(height: 16),
              const ProgressBar(currentStep: 3, totalSteps: 4),
              const SizedBox(height: 32),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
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
                            color: mediumGray,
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
                      if (_passwordStrength.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          height: 4,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE5E7EB),
                            borderRadius: BorderRadius.circular(2),
                          ),
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: _getPasswordStrengthWidth(),
                            child: Container(
                              decoration: BoxDecoration(
                                color: _getPasswordStrengthColor(),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _getPasswordStrengthLabel(),
                          style: GoogleFonts.roboto(
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                            color: _getPasswordStrengthColor(),
                          ),
                        ),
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
                            color: mediumGray,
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
            ],
          ),
        ),
      ),
    );
  }
}
