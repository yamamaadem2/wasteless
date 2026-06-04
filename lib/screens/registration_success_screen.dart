import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../widgets/primary_button.dart';

class RegistrationSuccessScreen extends StatefulWidget {
  const RegistrationSuccessScreen({super.key});

  @override
  State<RegistrationSuccessScreen> createState() => _RegistrationSuccessScreenState();
  
  static String getRoute(String role) => '/success?role=$role';
}

class _RegistrationSuccessScreenState extends State<RegistrationSuccessScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _checkmarkAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.6, curve: Curves.elasticOut),
      ),
    );

    _checkmarkAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.4, 1.0, curve: Curves.easeOut),
      ),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _getHomeRoute(BuildContext context) {
    final uri = GoRouterState.of(context).uri;
    final role = uri.queryParameters['role'] ?? 'business';
    switch (role) {
      case 'customer':
        return '/customer/home';
      case 'charity':
        return '/charity/home';
      default:
        return '/business/home';
    }
  }

  String _getSuccessMessage(BuildContext context) {
    final uri = GoRouterState.of(context).uri;
    final role = uri.queryParameters['role'] ?? 'business';
    switch (role) {
      case 'customer':
        return 'Your customer account has been created. Start exploring discounted surplus food near you.';
      case 'charity':
        return 'Your charity account has been created. Start receiving food donations from local businesses.';
      default:
        return 'Your business account has been created. Start listing your surplus food today.';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ScaleTransition(
                  scale: _scaleAnimation,
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: CustomPaint(
                      painter: CheckmarkPainter(_checkmarkAnimation.value),
                      child: const SizedBox(),
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                Text(
                  'You\'re All Set!',
                  style: GoogleFonts.playfairDisplay(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  _getSuccessMessage(context),
                  style: AppTextStyles.bodyWhite(context).copyWith(
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 48),
                PrimaryButton(
                  text: 'Get Started',
                  isOutlined: true,
                  onPressed: () => context.go(_getHomeRoute(context)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CheckmarkPainter extends CustomPainter {
  final double progress;

  CheckmarkPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final center = Offset(size.width / 2, size.height / 2);
    final checkmarkPath = Path();

    // Draw checkmark
    final startPoint = Offset(center.dx - 30, center.dy);
    final midPoint = Offset(center.dx - 10, center.dy + 20);
    final endPoint = Offset(center.dx + 30, center.dy - 20);

    if (progress > 0.5) {
      checkmarkPath.moveTo(startPoint.dx, startPoint.dy);
      checkmarkPath.lineTo(midPoint.dx, midPoint.dy);
    }

    if (progress > 0.7) {
      checkmarkPath.lineTo(endPoint.dx, endPoint.dy);
    }

    canvas.drawPath(checkmarkPath, paint);
  }

  @override
  bool shouldRepaint(CheckmarkPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
