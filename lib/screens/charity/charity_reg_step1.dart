import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../widgets/progress_bar.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/phone_input_field.dart';
import '../../utils/validators.dart';
import '../../providers/registration_provider.dart';
import '../../utils/registration_form_persistence.dart';
import '../../widgets/image_upload_field.dart';

class CharityRegStep1 extends StatefulWidget {
  const CharityRegStep1({super.key});

  @override
  State<CharityRegStep1> createState() => _CharityRegStep1State();
}

class _CharityRegStep1State extends State<CharityRegStep1> {
  final _formKey = GlobalKey<FormState>();
  final _orgNameController = TextEditingController();
  final _regNumberController = TextEditingController();
  final _phoneController = TextEditingController();
  final _orgNameFocus = FocusNode();
  final _regNumberFocus = FocusNode();
  final _phoneFocus = FocusNode();
  PickedImageData? _logo;
  bool _restoredFromProvider = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_restoredFromProvider) {
        _orgNameFocus.requestFocus();
      }
    });
    // Listen to text changes to update button state
    _orgNameController.addListener(_updateButtonState);
    _phoneController.addListener(_updateButtonState);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_restoredFromProvider) return;
    _restoredFromProvider = true;
    final reg = Provider.of<RegistrationProvider>(context, listen: false);
    if (reg.charityOrganizationName != null) {
      _orgNameController.text = reg.charityOrganizationName!;
    }
    if (reg.charityRegistrationNumber != null) {
      _regNumberController.text = reg.charityRegistrationNumber!;
    }
    if (reg.charityPhone != null) {
      _phoneController.text = registrationPhoneForDisplay(reg.charityPhone);
    }
    _logo = registrationLogoFromProvider(
      reg.charityLogoBytes,
      reg.charityLogoMimeType,
    );
  }

  void _persistToProvider() {
    final reg = Provider.of<RegistrationProvider>(context, listen: false);
    reg.setCharityStep1(
      _orgNameController.text.trim(),
      _regNumberController.text.trim().isEmpty ? null : _regNumberController.text.trim(),
      _phoneController.text.trim().replaceAll(' ', ''),
    );
    reg.setCharityLogo(_logo?.bytes, _logo?.mimeType);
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
    _orgNameController.removeListener(_updateButtonState);
    _phoneController.removeListener(_updateButtonState);
    _orgNameController.dispose();
    _regNumberController.dispose();
    _phoneController.dispose();
    _orgNameFocus.dispose();
    _regNumberFocus.dispose();
    _phoneFocus.dispose();
    super.dispose();
  }

  void _updateButtonState() {
    setState(() {});
  }

  bool _isFormValid() {
    return _orgNameController.text.trim().isNotEmpty &&
        _phoneController.text.trim().isNotEmpty;
  }

  void _handleContinue() {
    if (_formKey.currentState!.validate()) {
      _persistToProvider();
      context.go('/register/charity/2');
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
                        'Organization Information',
                        style: GoogleFonts.roboto(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: darkGray,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Tell us about your organization',
                        style: GoogleFonts.roboto(
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          color: mediumGray,
                        ),
                      ),
                      const SizedBox(height: 24),
                      // Organization Name
                      CustomTextField(
                        hint: 'Organization Name',
                        controller: _orgNameController,
                        autofocus: true,
                        focusNode: _orgNameFocus,
                        textInputAction: TextInputAction.next,
                        onSubmitted: () => _regNumberFocus.requestFocus(),
                        validator: (value) => Validators.validateName(value, 'Organization name'),
                      ),
                      const SizedBox(height: 16),
                      // Registration Number (Optional)
                      CustomTextField(
                        hint: 'Registration Number (Optional)',
                        controller: _regNumberController,
                        keyboardType: TextInputType.number,
                        focusNode: _regNumberFocus,
                        textInputAction: TextInputAction.next,
                        onSubmitted: () => _phoneFocus.requestFocus(),
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      ),
                      const SizedBox(height: 16),
                      ImageUploadField(
                        label: 'Upload Organization Logo',
                        allowSvg: true,
                        value: _logo,
                        onChanged: (picked) => setState(() => _logo = picked),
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
