import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../widgets/app_text_field.dart';
import '../widgets/primary_button.dart';
import '../widgets/step_indicator.dart';
import '../widgets/phone_field.dart';
import '../utils/validators.dart';
import '../models/charity_model.dart';

class CharityRegScreen extends StatefulWidget {
  const CharityRegScreen({super.key});

  @override
  State<CharityRegScreen> createState() => _CharityRegScreenState();
}

class _CharityRegScreenState extends State<CharityRegScreen> {
  final _formKey = GlobalKey<FormState>();
  final _orgNameController = TextEditingController();
  final _regNumberController = TextEditingController();
  final _areaController = TextEditingController();
  final _streetController = TextEditingController();
  final _buildingController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isLoading = false;
  String _passwordStrength = '';

  @override
  void dispose() {
    _orgNameController.dispose();
    _regNumberController.dispose();
    _areaController.dispose();
    _streetController.dispose();
    _buildingController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _checkPasswordStrength(String password) {
    if (password.isEmpty) {
      setState(() {
        _passwordStrength = '';
      });
      return;
    }

    int strength = 0;
    if (password.length >= 8) strength++;
    if (password.contains(RegExp(r'[a-z]'))) strength++;
    if (password.contains(RegExp(r'[A-Z]'))) strength++;
    if (password.contains(RegExp(r'[0-9]'))) strength++;
    if (password.contains(RegExp(r'[!@#\$%^&*(),.?":{}|<>]'))) strength++;

    setState(() {
      if (strength <= 2) {
        _passwordStrength = 'weak';
      } else if (strength <= 3) {
        _passwordStrength = 'medium';
      } else {
        _passwordStrength = 'strong';
      }
    });
  }

  Color _getPasswordStrengthColor() {
    switch (_passwordStrength) {
      case 'weak':
        return AppColors.error;
      case 'medium':
        return AppColors.accent;
      case 'strong':
        return AppColors.success;
      default:
        return Colors.transparent;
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
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      final charityModel = CharityModel(
        organizationName: _orgNameController.text.trim(),
        registrationNumber: _regNumberController.text.trim(),
        area: _areaController.text.trim(),
        streetName: _streetController.text.trim(),
        buildingNumber: _buildingController.text.trim(),
        phoneNumber: _phoneController.text.trim().replaceAll(' ', ''),
        email: _emailController.text.trim(),
        password: _passwordController.text, // TODO: Hash before storing
      );

      // Print toMap() to console
      print('Charity Registration Data:');
      print(charityModel.toMap());

      // Show loading for 1.5s
      await Future.delayed(const Duration(milliseconds: 1500));

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        context.go('/success?role=charity');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: _isLoading ? null : () => context.pop(),
        ),
        title: Text(
          'Step 1 of 1',
          style: GoogleFonts.roboto(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.disabled,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
                  const StepIndicator(
                    currentStep: 0,
                    labels: ['Organization Info', 'Address', 'Account'],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Register Your Charity',
                    style: AppTextStyles.heading3(context),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Help us connect you with food donors',
                    style: AppTextStyles.subtitle(context),
                  ),
                  const SizedBox(height: 24),
                  AppTextField(
                    label: 'Organization Name',
                    hint: 'Enter organization name',
                    controller: _orgNameController,
                    prefixIcon: const Icon(Icons.groups_outlined, color: AppColors.primary),
                    isRequired: true,
                    validator: (value) => Validators.validateName(value, 'Organization name'),
                  ),
                  const SizedBox(height: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          RichText(
                            text: TextSpan(
                              style: GoogleFonts.roboto(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textPrimary,
                              ),
                              children: [
                                const TextSpan(text: 'Registration Number'),
                                const TextSpan(
                                  text: ' *',
                                  style: TextStyle(color: AppColors.error),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Tooltip(
                            message: 'Your official charity registration number',
                            child: const Icon(
                              Icons.info_outline,
                              color: AppColors.primary,
                              size: 16,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _regNumberController,
                        decoration: InputDecoration(
                          hintText: 'Enter registration number',
                          hintStyle: TextStyle(
                            color: AppColors.textSecondary.withValues(alpha: 0.5),
                          ),
                          filled: true,
                          fillColor: AppColors.inputFill,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: AppColors.primary, width: 2),
                          ),
                          errorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: AppColors.error, width: 1),
                          ),
                          focusedErrorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: AppColors.error, width: 2),
                          ),
                          errorStyle: GoogleFonts.roboto(
                            fontSize: 12,
                            fontWeight: FontWeight.normal,
                            color: AppColors.error,
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                        ),
                        validator: Validators.validateRegistrationNumber,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.inputBorder,
                        width: 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Address Details',
                              style: AppTextStyles.body(context).copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        AppTextField(
                          label: 'Area',
                          hint: 'e.g., Abdoun, Sweifieh',
                          controller: _areaController,
                          isRequired: true,
                          validator: Validators.validateArea,
                        ),
                        const SizedBox(height: 16),
                        AppTextField(
                          label: 'Street Name',
                          hint: 'Enter street name',
                          controller: _streetController,
                          isRequired: true,
                          validator: Validators.validateStreetName,
                        ),
                        const SizedBox(height: 16),
                        AppTextField(
                          label: 'Building Number',
                          hint: 'Enter building number',
                          controller: _buildingController,
                          keyboardType: TextInputType.number,
                          isRequired: true,
                          validator: Validators.validateBuildingNumber,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  PhoneField(
                    label: 'Phone Number',
                    controller: _phoneController,
                    isRequired: true,
                    validator: Validators.validatePhone,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'Email',
                    hint: 'Enter your email',
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    prefixIcon: const Icon(Icons.mail_outline, color: AppColors.primary),
                    isRequired: true,
                    validator: Validators.validateEmail,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'Password',
                    hint: 'Enter your password',
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    prefixIcon: const Icon(Icons.lock_outline, color: AppColors.primary),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: AppColors.textSecondary,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                    ),
                    isRequired: true,
                    onChanged: _checkPasswordStrength,
                    validator: Validators.validatePassword,
                  ),
                  if (_passwordStrength.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.inputFill,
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
                  ],
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'Confirm Password',
                    hint: 'Confirm your password',
                    controller: _confirmPasswordController,
                    obscureText: _obscureConfirmPassword,
                    prefixIcon: const Icon(Icons.lock_outline, color: AppColors.primary),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureConfirmPassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: AppColors.textSecondary,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscureConfirmPassword = !_obscureConfirmPassword;
                        });
                      },
                    ),
                    isRequired: true,
                    validator: (value) => Validators.validateConfirmPassword(
                      value,
                      _passwordController.text,
                    ),
                  ),
                  const SizedBox(height: 32),
                  PrimaryButton(
                    text: 'Complete Registration',
                    onPressed: _isLoading ? null : _handleRegister,
                    isLoading: _isLoading,
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
