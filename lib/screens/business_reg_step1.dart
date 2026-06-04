import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../utils/app_pickers.dart';
import '../widgets/progress_bar.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/phone_input_field.dart';
import '../utils/validators.dart';
import '../providers/registration_provider.dart';
import '../utils/registration_form_persistence.dart';
import '../widgets/image_upload_field.dart';

class BusinessRegStep1 extends StatefulWidget {
  const BusinessRegStep1({super.key});

  @override
  State<BusinessRegStep1> createState() => _BusinessRegStep1State();
}

class _BusinessRegStep1State extends State<BusinessRegStep1> {
  final _formKey = GlobalKey<FormState>();
  final _businessNameController = TextEditingController();
  final _regNumberController = TextEditingController();
  final _phoneController = TextEditingController();
  final _businessNameFocus = FocusNode();
  final _regNumberFocus = FocusNode();
  final _phoneFocus = FocusNode();
  String? _selectedBusinessType;
  TimeOfDay? _openingTime;
  TimeOfDay? _closingTime;
  String? _openingTimeError;
  String? _closingTimeError;
  PickedImageData? _logo;
  bool _restoredFromProvider = false;

  final List<String> _businessTypes = [
    'Bakery',
    'Restaurant',
    'Café',
    'Grocery Store',
    'Supermarket',
    'Food Truck',
    'Catering Service',
    'Hotel',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_restoredFromProvider) {
        _businessNameFocus.requestFocus();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_restoredFromProvider) return;
    _restoredFromProvider = true;
    final reg = Provider.of<RegistrationProvider>(context, listen: false);
    if (reg.businessName != null) {
      _businessNameController.text = reg.businessName!;
    }
    if (reg.businessRegistrationNumber != null) {
      _regNumberController.text = reg.businessRegistrationNumber!;
    }
    if (reg.businessType != null && reg.businessType!.isNotEmpty) {
      _selectedBusinessType = reg.businessType;
    }
    if (reg.businessPhone != null) {
      _phoneController.text = registrationPhoneForDisplay(reg.businessPhone);
    }
    _openingTime = reg.openingTime;
    _closingTime = reg.closingTime;
    _logo = registrationLogoFromProvider(
      reg.businessLogoBytes,
      reg.businessLogoMimeType,
    );
  }

  void _persistToProvider() {
    final reg = Provider.of<RegistrationProvider>(context, listen: false);
    reg.setBusinessLogo(_logo?.bytes, _logo?.mimeType);
    final opening = _openingTime ?? reg.openingTime;
    final closing = _closingTime ?? reg.closingTime;
    if (opening == null || closing == null) return;
    reg.setBusinessStep1(
      _businessNameController.text.trim(),
      _regNumberController.text.trim().isEmpty ? null : _regNumberController.text.trim(),
      _selectedBusinessType ?? reg.businessType ?? '',
      _phoneController.text.trim().replaceAll(' ', ''),
      opening,
      closing,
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
    _businessNameController.dispose();
    _regNumberController.dispose();
    _phoneController.dispose();
    _businessNameFocus.dispose();
    _regNumberFocus.dispose();
    _phoneFocus.dispose();
    super.dispose();
  }

  Future<void> _selectTime(BuildContext context, bool isOpening) async {
    final TimeOfDay? picked = await showAppTimePicker(
      context,
      initialTime: isOpening
          ? (_openingTime ?? const TimeOfDay(hour: 9, minute: 0))
          : (_closingTime ?? const TimeOfDay(hour: 17, minute: 0)),
    );
    if (picked != null) {
      setState(() {
        if (isOpening) {
          _openingTime = picked;
          _openingTimeError = null;
        } else {
          _closingTime = picked;
          _closingTimeError = null;
        }
      });
    }
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  bool _validateTimes() {
    setState(() {
      _openingTimeError = _openingTime == null ? 'Opening time is required' : null;
      _closingTimeError = _closingTime == null ? 'Closing time is required' : null;
    });
    return _openingTime != null && _closingTime != null;
  }

  bool _isFormValid() {
    return _businessNameController.text.trim().isNotEmpty &&
        _selectedBusinessType != null &&
        _phoneController.text.trim().isNotEmpty &&
        _openingTime != null &&
        _closingTime != null;
  }

  void _handleContinue() {
    if (_formKey.currentState!.validate() && _validateTimes()) {
      final regProvider = Provider.of<RegistrationProvider>(context, listen: false);
      final phoneNumber = _phoneController.text.trim().replaceAll(' ', '');
      regProvider.setBusinessStep1(
        _businessNameController.text.trim(),
        _regNumberController.text.trim().isEmpty ? null : _regNumberController.text.trim(),
        _selectedBusinessType!,
        phoneNumber,
        _openingTime!,
        _closingTime!,
      );
      regProvider.setBusinessLogo(_logo?.bytes, _logo?.mimeType);
      context.go('/register/business/2');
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
              const ProgressBar(currentStep: 1, totalSteps: 4),
              const SizedBox(height: 32),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Business Information',
                        style: GoogleFonts.roboto(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: darkGray,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Tell us about your business',
                        style: GoogleFonts.roboto(
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          color: mediumGray,
                        ),
                      ),
                      const SizedBox(height: 24),
                      // Business Name
                      CustomTextField(
                        hint: 'Business Name',
                        controller: _businessNameController,
                        autofocus: true,
                        focusNode: _businessNameFocus,
                        textInputAction: TextInputAction.next,
                        onSubmitted: () => _regNumberFocus.requestFocus(),
                        validator: (value) => Validators.validateName(value, 'Business name'),
                      ),
                      const SizedBox(height: 16),
                      // Registration Number (Optional)
                      CustomTextField(
                        hint: 'Registration Number (Optional)',
                        controller: _regNumberController,
                        keyboardType: TextInputType.number,
                        focusNode: _regNumberFocus,
                        textInputAction: TextInputAction.next,
                        onSubmitted: () => FocusScope.of(context).nextFocus(),
                        validator: Validators.validateRegistrationNumber,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      ),
                      const SizedBox(height: 16),
                      // Business Type dropdown
                      DropdownButtonFormField<String>(
                        value: _selectedBusinessType,
                        decoration: InputDecoration(
                          hintText: 'Business Type',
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
                        items: _businessTypes.map((String type) {
                          return DropdownMenuItem<String>(
                            value: type,
                            child: Text(
                              type,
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
                            _selectedBusinessType = newValue;
                          });
                        },
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Business type is required';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      ImageUploadField(
                        label: 'Upload Company Logo',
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
                      const SizedBox(height: 24),
                      // Operating Hours Section
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: defaultBgColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: defaultBorderColor, width: 1),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Opening',
                                        style: GoogleFonts.roboto(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w400,
                                          color: mediumGray,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      GestureDetector(
                                        onTap: () => _selectTime(context, true),
                                        child: Container(
                                          height: 56,
                                          padding: const EdgeInsets.symmetric(horizontal: 16),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border.all(
                                              color: _openingTimeError != null
                                                  ? errorBorderColor
                                                  : (_openingTime != null
                                                      ? focusedBorderColor
                                                      : defaultBorderColor),
                                              width: _openingTimeError != null || _openingTime != null ? 2 : 1,
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  _openingTime != null
                                                      ? _formatTime(_openingTime!)
                                                      : '00:00 AM',
                                                  style: GoogleFonts.roboto(
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w400,
                                                    color: _openingTime != null
                                                        ? darkGray
                                                        : placeholderColor,
                                                  ),
                                                ),
                                              ),
                                              Icon(
                                                Icons.access_time,
                                                color: _openingTime != null ? greenColor : mediumGray,
                                                size: 20,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      if (_openingTimeError != null) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          _openingTimeError!,
                                          style: GoogleFonts.roboto(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w400,
                                            color: errorBorderColor,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Closing',
                                        style: GoogleFonts.roboto(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w400,
                                          color: mediumGray,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      GestureDetector(
                                        onTap: () => _selectTime(context, false),
                                        child: Container(
                                          height: 56,
                                          padding: const EdgeInsets.symmetric(horizontal: 16),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border.all(
                                              color: _closingTimeError != null
                                                  ? errorBorderColor
                                                  : (_closingTime != null
                                                      ? focusedBorderColor
                                                      : defaultBorderColor),
                                              width: _closingTimeError != null || _closingTime != null ? 2 : 1,
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  _closingTime != null
                                                      ? _formatTime(_closingTime!)
                                                      : '00:00 PM',
                                                  style: GoogleFonts.roboto(
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w400,
                                                    color: _closingTime != null
                                                        ? darkGray
                                                        : placeholderColor,
                                                  ),
                                                ),
                                              ),
                                              Icon(
                                                Icons.access_time,
                                                color: _closingTime != null ? greenColor : mediumGray,
                                                size: 20,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      if (_closingTimeError != null) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          _closingTimeError!,
                                          style: GoogleFonts.roboto(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w400,
                                            color: errorBorderColor,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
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
