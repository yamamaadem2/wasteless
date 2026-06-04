import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../widgets/progress_bar.dart';
import '../../widgets/custom_text_field.dart';
import '../../utils/validators.dart';
import '../../providers/registration_provider.dart';

class CharityRegStep2 extends StatefulWidget {
  const CharityRegStep2({super.key});

  @override
  State<CharityRegStep2> createState() => _CharityRegStep2State();
}

class _CharityRegStep2State extends State<CharityRegStep2> {
  final _formKey = GlobalKey<FormState>();
  final _areaController = TextEditingController();
  final _streetController = TextEditingController();
  final _buildingController = TextEditingController();
  final _areaFocus = FocusNode();
  final _streetFocus = FocusNode();
  final _buildingFocus = FocusNode();
  bool _restoredFromProvider = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_restoredFromProvider) {
        _areaFocus.requestFocus();
      }
    });
    _areaController.addListener(_updateButtonState);
    _streetController.addListener(_updateButtonState);
    _buildingController.addListener(_updateButtonState);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_restoredFromProvider) return;
    _restoredFromProvider = true;
    final reg = Provider.of<RegistrationProvider>(context, listen: false);
    if (reg.charityArea != null) {
      _areaController.text = reg.charityArea!;
    }
    if (reg.charityStreetName != null) {
      _streetController.text = reg.charityStreetName!;
    }
    if (reg.charityBuildingNumber != null) {
      _buildingController.text = reg.charityBuildingNumber!;
    }
  }

  void _persistToProvider() {
    final reg = Provider.of<RegistrationProvider>(context, listen: false);
    reg.setCharityStep2(
      _areaController.text.trim(),
      _streetController.text.trim(),
      _buildingController.text.trim(),
    );
  }

  void _handleBack() {
    _persistToProvider();
    if (Navigator.of(context).canPop()) {
      context.pop();
    } else {
      context.go('/register/charity/1');
    }
  }

  @override
  void dispose() {
    _areaController.removeListener(_updateButtonState);
    _streetController.removeListener(_updateButtonState);
    _buildingController.removeListener(_updateButtonState);
    _areaController.dispose();
    _streetController.dispose();
    _buildingController.dispose();
    _areaFocus.dispose();
    _streetFocus.dispose();
    _buildingFocus.dispose();
    super.dispose();
  }

  void _updateButtonState() {
    setState(() {});
  }

  bool _isFormValid() {
    return _areaController.text.trim().isNotEmpty &&
        _streetController.text.trim().isNotEmpty &&
        _buildingController.text.trim().isNotEmpty;
  }

  void _handleContinue() {
    if (_formKey.currentState!.validate()) {
      _persistToProvider();
      context.go('/register/charity/3');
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
              const ProgressBar(currentStep: 2, totalSteps: 3),
              const SizedBox(height: 32),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Address',
                        style: GoogleFonts.roboto(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: darkGray,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Where is your organization located?',
                        style: GoogleFonts.roboto(
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          color: mediumGray,
                        ),
                      ),
                      const SizedBox(height: 24),
                      // Area
                      CustomTextField(
                        hint: 'Area',
                        controller: _areaController,
                        autofocus: true,
                        focusNode: _areaFocus,
                        textInputAction: TextInputAction.next,
                        onSubmitted: () => _streetFocus.requestFocus(),
                        validator: Validators.validateArea,
                      ),
                      const SizedBox(height: 16),
                      // Street Name
                      CustomTextField(
                        hint: 'Street Name',
                        controller: _streetController,
                        focusNode: _streetFocus,
                        textInputAction: TextInputAction.next,
                        onSubmitted: () => _buildingFocus.requestFocus(),
                        validator: Validators.validateStreetName,
                      ),
                      const SizedBox(height: 16),
                      // Building Number
                      CustomTextField(
                        hint: 'Building Number',
                        controller: _buildingController,
                        keyboardType: TextInputType.number,
                        focusNode: _buildingFocus,
                        textInputAction: TextInputAction.done,
                        validator: Validators.validateBuildingNumber,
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
