import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import '../../widgets/progress_bar.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/location_picker_screen.dart';
import '../../utils/validators.dart';
import '../../providers/registration_provider.dart';

class CustomerRegStep2 extends StatefulWidget {
  const CustomerRegStep2({super.key});

  @override
  State<CustomerRegStep2> createState() => _CustomerRegStep2State();
}

class _CustomerRegStep2State extends State<CustomerRegStep2> {
  final _formKey = GlobalKey<FormState>();
  final _areaController = TextEditingController();
  final _streetController = TextEditingController();
  final _buildingController = TextEditingController();
  final _zipCodeController = TextEditingController();
  final _areaFocus = FocusNode();
  final _streetFocus = FocusNode();
  final _buildingFocus = FocusNode();
  final _zipCodeFocus = FocusNode();
  double? _selectedLatitude;
  double? _selectedLongitude;
  bool _restoredFromProvider = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_restoredFromProvider) {
        _areaFocus.requestFocus();
      }
    });
    // Listen to text changes to update button state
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
    if (reg.customerArea != null) {
      _areaController.text = reg.customerArea!;
    }
    if (reg.customerStreetName != null) {
      _streetController.text = reg.customerStreetName!;
    }
    if (reg.customerBuildingNumber != null) {
      _buildingController.text = reg.customerBuildingNumber!;
    }
    if (reg.customerZipCode != null) {
      _zipCodeController.text = reg.customerZipCode!;
    }
    _selectedLatitude = reg.customerLatitude;
    _selectedLongitude = reg.customerLongitude;
  }

  void _persistToProvider() {
    final reg = Provider.of<RegistrationProvider>(context, listen: false);
    reg.setCustomerStep2(
      _areaController.text.trim(),
      _streetController.text.trim(),
      _buildingController.text.trim(),
      _zipCodeController.text.trim().isEmpty ? null : _zipCodeController.text.trim(),
      latitude: _selectedLatitude,
      longitude: _selectedLongitude,
    );
  }

  void _handleBack() {
    _persistToProvider();
    if (Navigator.of(context).canPop()) {
      context.pop();
    } else {
      context.go('/register/customer/1');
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
    _zipCodeController.dispose();
    _areaFocus.dispose();
    _streetFocus.dispose();
    _buildingFocus.dispose();
    _zipCodeFocus.dispose();
    super.dispose();
  }

  void _updateButtonState() {
    setState(() {});
  }

  bool _isFormValid() {
    return _areaController.text.trim().isNotEmpty &&
        _streetController.text.trim().isNotEmpty &&
        _buildingController.text.trim().isNotEmpty &&
        _selectedLatitude != null &&
        _selectedLongitude != null;
  }

  Future<void> _pickLocation() async {
    final LatLng? result = await Navigator.push<LatLng>(
      context,
      MaterialPageRoute(
        builder: (context) => LocationPickerScreen(
          initialLatitude: _selectedLatitude,
          initialLongitude: _selectedLongitude,
        ),
      ),
    );

    if (result != null) {
      setState(() {
        _selectedLatitude = result.latitude;
        _selectedLongitude = result.longitude;
      });
    }
  }

  void _handleContinue() {
    if (_formKey.currentState!.validate()) {
      _persistToProvider();
      context.go('/register/customer/3');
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
                        'Where do you live?',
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
                        textInputAction: TextInputAction.next,
                        onSubmitted: () => _zipCodeFocus.requestFocus(),
                        validator: Validators.validateBuildingNumber,
                      ),
                      const SizedBox(height: 16),
                      // ZIP Code
                      CustomTextField(
                        hint: 'ZIP Code (Optional)',
                        controller: _zipCodeController,
                        keyboardType: TextInputType.number,
                        focusNode: _zipCodeFocus,
                        textInputAction: TextInputAction.done,
                        validator: Validators.validateZipCode,
                      ),
                      const SizedBox(height: 24),
                      // Location picker section
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF9FAFB),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _selectedLatitude != null && _selectedLongitude != null
                                ? const Color(0xFF519A66)
                                : const Color(0xFFE5E7EB),
                            width: _selectedLatitude != null && _selectedLongitude != null ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF519A66).withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.location_on,
                                    color: Color(0xFF519A66),
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Your Location',
                                        style: GoogleFonts.roboto(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: darkGray,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _selectedLatitude != null && _selectedLongitude != null
                                            ? 'Location selected'
                                            : 'Tap to select on map',
                                        style: GoogleFonts.roboto(
                                          fontSize: 13,
                                          color: _selectedLatitude != null && _selectedLongitude != null
                                              ? const Color(0xFF519A66)
                                              : mediumGray,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: _pickLocation,
                                icon: Icon(
                                  _selectedLatitude != null && _selectedLongitude != null
                                      ? Icons.edit_location_alt
                                      : Icons.add_location_alt,
                                  size: 18,
                                ),
                                label: Text(
                                  _selectedLatitude != null && _selectedLongitude != null
                                      ? 'Change Location'
                                      : 'Select Location on Map',
                                  style: GoogleFonts.roboto(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: greenColor,
                                  side: const BorderSide(color: greenColor),
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ),
                            if (_selectedLatitude != null && _selectedLongitude != null) ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.check_circle,
                                      color: Color(0xFF519A66),
                                      size: 16,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Lat: ${_selectedLatitude!.toStringAsFixed(6)}, Lng: ${_selectedLongitude!.toStringAsFixed(6)}',
                                        style: GoogleFonts.roboto(
                                          fontSize: 11,
                                          color: mediumGray,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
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
