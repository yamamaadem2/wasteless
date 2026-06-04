import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../widgets/role_card.dart';

enum UserRole { customer, business, charity }

class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  UserRole? selectedRole;
  late final TapGestureRecognizer _loginTapRecognizer;

  @override
  void initState() {
    super.initState();
    _loginTapRecognizer = TapGestureRecognizer();
  }

  @override
  void dispose() {
    _loginTapRecognizer.dispose();
    super.dispose();
  }

  void _navigateToRegistration() {
    if (selectedRole == null) return;

    switch (selectedRole!) {
      case UserRole.customer:
        context.go('/register/customer/1');
        break;
      case UserRole.business:
        context.go('/register/business/1');
        break;
              case UserRole.charity:
                context.go('/register/charity/1');
                break;
    }
  }

  @override
  Widget build(BuildContext context) {
    const greenColor = Color(0xFF519A66);
    const darkGray = Color(0xFF1F2937);
    const mediumGray = Color(0xFF6B7280);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Section
              Text(
                'Join Wasteless',
                style: GoogleFonts.roboto(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: darkGray,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Choose how you want to use the app',
                style: GoogleFonts.roboto(
                  fontSize: 15,
                  fontWeight: FontWeight.w400,
                  color: mediumGray,
                ),
              ),
              const SizedBox(height: 48),
              // Selection Cards
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      RoleCard(
                        title: 'Customer',
                        subtitle: 'Buy discounted surplus food',
                        icon: Icons.person_outline,
                        isSelected: selectedRole == UserRole.customer,
                        onTap: () {
                          setState(() {
                            selectedRole = UserRole.customer;
                          });
                        },
                      ),
                      const SizedBox(height: 16),
                      RoleCard(
                        title: 'Business',
                        subtitle: 'List surplus items and receive insights',
                        icon: Icons.store_outlined,
                        isSelected: selectedRole == UserRole.business,
                        onTap: () {
                          setState(() {
                            selectedRole = UserRole.business;
                          });
                        },
                      ),
                      const SizedBox(height: 16),
                      RoleCard(
                        title: 'Charity',
                        subtitle: 'Receive unsold surplus food',
                        icon: Icons.favorite_outline,
                        isSelected: selectedRole == UserRole.charity,
                        onTap: () {
                          setState(() {
                            selectedRole = UserRole.charity;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
              // Action Section
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: selectedRole != null ? _navigateToRegistration : null,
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
              const SizedBox(height: 16),
              // Login link
              Center(
                child: RichText(
                  text: TextSpan(
                    style: GoogleFonts.roboto(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: mediumGray,
                    ),
                    children: [
                      const TextSpan(text: 'Already have an account? '),
                      TextSpan(
                        text: 'Login',
                        style: GoogleFonts.roboto(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: greenColor,
                        ),
                        recognizer: _loginTapRecognizer
                          ..onTap = () => context.go('/login'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
