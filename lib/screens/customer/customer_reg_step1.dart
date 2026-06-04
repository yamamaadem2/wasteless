import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../widgets/progress_bar.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/phone_input_field.dart';
import '../../utils/validators.dart';
import '../../providers/registration_provider.dart';
import '../../utils/registration_form_persistence.dart';

class CustomerRegStep1 extends StatefulWidget {
  const CustomerRegStep1({super.key});

  @override
  State<CustomerRegStep1> createState() => _CustomerRegStep1State();
}

class _CustomerRegStep1State extends State<CustomerRegStep1> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _firstNameFocus = FocusNode();
  final _lastNameFocus = FocusNode();
  final _phoneFocus = FocusNode();
  String? _selectedGender;
  bool _restoredFromProvider = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_restoredFromProvider) {
        _firstNameFocus.requestFocus();
      }
    });
    // Listen to text changes to update button state
    _firstNameController.addListener(_updateButtonState);
    _lastNameController.addListener(_updateButtonState);
    _phoneController.addListener(_updateButtonState);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_restoredFromProvider) return;
    _restoredFromProvider = true;
    final reg = Provider.of<RegistrationProvider>(context, listen: false);
    if (reg.customerFirstName != null) {
      _firstNameController.text = reg.customerFirstName!;
    }
    if (reg.customerLastName != null) {
      _lastNameController.text = reg.customerLastName!;
    }
    if (reg.customerGender != null && reg.customerGender!.isNotEmpty) {
      _selectedGender = reg.customerGender;
    }
    if (reg.customerPhone != null) {
      _phoneController.text = registrationPhoneForDisplay(reg.customerPhone);
    }
  }

  void _persistToProvider() {
    final reg = Provider.of<RegistrationProvider>(context, listen: false);
    reg.setCustomerStep1(
      _firstNameController.text.trim(),
      _lastNameController.text.trim(),
      _selectedGender ?? reg.customerGender ?? '',
      _phoneController.text.trim().replaceAll(' ', ''),
    );
  }

  void _handleBack() {
    _persistToProvider();
    if (Navigator.of(context).canPop()) {
      context.pop();
    } else {
      context.go('/role-select');
    }
  }

  @override
  void dispose() {
    _firstNameController.removeListener(_updateButtonState);
    _lastNameController.removeListener(_updateButtonState);
    _phoneController.removeListener(_updateButtonState);
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _firstNameFocus.dispose();
    _lastNameFocus.dispose();
    _phoneFocus.dispose();
    super.dispose();
  }

  void _updateButtonState() {
    setState(() {});
  }

  bool _isFormValid() {
    return _firstNameController.text.trim().isNotEmpty &&
        _lastNameController.text.trim().isNotEmpty &&
        _selectedGender != null &&
        _phoneController.text.trim().isNotEmpty;
  }

  void _handleContinue() {
    if (_formKey.currentState!.validate()) {
      _persistToProvider();
      context.go('/register/customer/2');
    }
  }

  @override
  Widget build(BuildContext context) {
    const darkGray = Color(0xFF1F2937);
    const mediumGray = Color(0xFF6B7280);
    const placeholderColor = Color(0xFF9CA3AF);
    const greenColor = Color(0xFF519A66);
    const defaultBgColor = Color(0xFFF9FAFB);
    const defaultBorderColor = Color(0xFFE5E7EB);
    const focusedBorderColor = Color(0xFF519A66);
    const errorBorderColor = Color(0xFFEF4444);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: darkGray),
          onPressed: _handleBack,
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.disabled,
          child: Column(
            children: [
              const SizedBox(height: 16),
              const ProgressBar(currentStep: 1, totalSteps: 3),
              const SizedBox(height: 32),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Personal Information',
                        style: GoogleFonts.roboto(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: darkGray,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Tell us about yourself',
                        style: GoogleFonts.roboto(
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          color: mediumGray,
                        ),
                      ),
                      const SizedBox(height: 24),
                      // First Name
                      CustomTextField(
                        hint: 'First Name',
                        controller: _firstNameController,
                        autofocus: true,
                        focusNode: _firstNameFocus,
                        textInputAction: TextInputAction.next,
                        onSubmitted: () => _lastNameFocus.requestFocus(),
                        validator: (value) => Validators.validateName(value, 'First name'),
                      ),
                      const SizedBox(height: 16),
                      // Last Name
                      CustomTextField(
                        hint: 'Last Name',
                        controller: _lastNameController,
                        focusNode: _lastNameFocus,
                        textInputAction: TextInputAction.next,
                        onSubmitted: () => FocusScope.of(context).nextFocus(),
                        validator: (value) => Validators.validateName(value, 'Last name'),
                      ),
                      const SizedBox(height: 16),
                      // Gender dropdown
                      DropdownButtonFormField<String>(
                        value: _selectedGender,
                        decoration: InputDecoration(
                          hintText: 'Gender',
                          hintStyle: GoogleFonts.roboto(
                            fontSize: 15,
                            fontWeight: FontWeight.w400,
                            color: placeholderColor,
                          ),
                          filled: true,
                          fillColor: defaultBgColor,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: defaultBorderColor, width: 1),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: defaultBorderColor, width: 1),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: focusedBorderColor, width: 2),
                          ),
                          errorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: errorBorderColor, width: 2),
                          ),
                          focusedErrorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: errorBorderColor, width: 2),
                          ),
                          errorStyle: GoogleFonts.roboto(
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                            color: errorBorderColor,
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          suffixIcon: const Icon(Icons.keyboard_arrow_down, color: mediumGray),
                        ),
                        items: ['Male', 'Female'].map((String gender) {
                          return DropdownMenuItem<String>(
                            value: gender,
                            child: Text(
                              gender,
                              style: GoogleFonts.roboto(
                                fontSize: 15,
                                fontWeight: FontWeight.w400,
                                color: darkGray,
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: (String? newValue) {
                          setState(() {
                            _selectedGender = newValue;
                          });
                          _updateButtonState();
                        },
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Gender is required';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      // Phone Number
                      PhoneInputField(
                        controller: _phoneController,
                        focusNode: _phoneFocus,
                        textInputAction: TextInputAction.done,
                        validator: Validators.validatePhone,
                      ),
                      const SizedBox(height: 32),
                      // Continue button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isFormValid() ? _handleContinue : null,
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
                          child: Text(
                            'Continue',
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
