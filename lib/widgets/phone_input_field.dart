import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class PhoneInputField extends StatelessWidget {
  final TextEditingController? controller;
  final String? Function(String?)? validator;
  final FocusNode? focusNode;
  final TextInputAction? textInputAction;
  final void Function()? onSubmitted;

  const PhoneInputField({
    super.key,
    this.controller,
    this.validator,
    this.focusNode,
    this.textInputAction,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    const defaultBgColor = Color(0xFFF9FAFB);
    const defaultBorderColor = Color(0xFFE5E7EB);
    const focusedBorderColor = Color(0xFF519A66);
    const errorBorderColor = Color(0xFFEF4444);
    const placeholderColor = Color(0xFF9CA3AF);

    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: TextInputType.phone,
      focusNode: focusNode,
      textInputAction: textInputAction,
      onFieldSubmitted: onSubmitted != null ? (_) => onSubmitted!() : null,
      style: GoogleFonts.roboto(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        color: const Color(0xFF1F2937),
      ),
      decoration: InputDecoration(
        hintText: '7xxxxxxxx',
        hintStyle: GoogleFonts.roboto(
          fontSize: 15,
          fontWeight: FontWeight.w400,
          color: placeholderColor,
        ),
        prefixIcon: Padding(
          padding: const EdgeInsets.only(left: 16, top: 16, bottom: 16),
          child: Text(
            '+962',
            style: GoogleFonts.roboto(
              fontSize: 15,
              fontWeight: FontWeight.w400,
              color: placeholderColor,
            ),
          ),
        ),
        prefixIconConstraints: const BoxConstraints(minWidth: 60),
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
      ),
    );
  }
}
