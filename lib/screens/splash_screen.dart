import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import '../providers/auth_provider.dart';
import '../models/user.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  static const _imagePaths = [
    'logo/one.png',
    'logo/two.png',
    'logo/three.png',
    'logo/four.png',
    'logo/five.png',
    'logo/six.png',
  ];

  List<ui.Image> _loadedImages = [];
  int _visibleCount = 0;
  bool _ready = false;

  static const _stepDelay = Duration(milliseconds: 500);

  @override
  void initState() {
    super.initState();
    _loadAndAnimate();
  }

  Future<ui.Image> _loadImage(String path) async {
    final data = await rootBundle.load(path);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    return frame.image;
  }

  Future<void> _loadAndAnimate() async {
    // Load all images first
    final images = await Future.wait(
      _imagePaths.map(_loadImage),
    );
    if (!mounted) return;
    setState(() {
      _loadedImages = images;
      _ready = true;
    });

    // Reveal one image at a time
    for (int i = 0; i < _loadedImages.length; i++) {
      await Future.delayed(_stepDelay);
      if (!mounted) return;
      setState(() => _visibleCount = i + 1);
    }

    // All 6 visible — hold then navigate
    await Future.delayed(const Duration(milliseconds: 900));
    if (mounted) _checkAuthAndNavigate();
  }

  Future<void> _checkAuthAndNavigate() async {
    if (!mounted) return;
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    try {
      await Future.any([
        _performAuthCheck(authProvider),
        Future.delayed(const Duration(seconds: 5))
            .then((_) => throw TimeoutException('Auth check timed out')),
      ]);
    } catch (e) {
      debugPrint('[SplashScreen] Error during auth check: $e');
      if (mounted) context.go('/login');
    }
  }

  Future<void> _performAuthCheck(AuthProvider authProvider) async {
    final currentUser = firebase_auth.FirebaseAuth.instance.currentUser;
    if (currentUser != null && mounted) {
      await authProvider.loadUserSession();
      if (!mounted) return;
      switch (authProvider.currentRole) {
        case UserRole.business:
          context.go('/business/home');
        case UserRole.customer:
          context.go('/customer/home');
        case UserRole.charity:
          context.go('/charity/home');
        default:
          context.go('/login');
      }
    } else {
      if (mounted) context.go('/login');
    }
  }

  @override
  void dispose() {
    for (final img in _loadedImages) {
      img.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: !_ready
            ? const SizedBox()
            : LayoutBuilder(
                builder: (context, constraints) {
                  final w = constraints.maxWidth;
                  final h = constraints.maxHeight;
                  return CustomPaint(
                    size: Size(w, h),
                    painter: _HeartPainter(
                      images: _loadedImages,
                      visibleCount: _visibleCount,
                    ),
                  );
                },
              ),
      ),
    );
  }
}

/// Paints all visible frames onto a single canvas using [BlendMode.multiply]
/// so the white backgrounds cancel out and only the green strokes accumulate.
class _HeartPainter extends CustomPainter {
  final List<ui.Image> images;
  final int visibleCount;

  const _HeartPainter({required this.images, required this.visibleCount});

  @override
  void paint(Canvas canvas, Size size) {
    if (visibleCount == 0 || images.isEmpty) return;

    // Fill background white so multiply blending starts clean
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = Colors.white,
    );

    final paint = Paint()..blendMode = BlendMode.multiply;

    // Crop src to exactly the heart content within the 433×577 PNG.
    // Measured by pixel analysis: combined bbox x=136..281, y=158..293.
    // Adding 20px padding on each side so edges aren't clipped.
    const double srcLeft = 116;   // 136 - 20
    const double srcTop  = 138;   // 158 - 20
    const double srcW    = 185;   // 145 + 40
    const double srcH    = 175;   // 135 + 40
    const src = Rect.fromLTWH(srcLeft, srcTop, srcW, srcH);

    // Draw at 45% of screen width, preserving the crop's aspect ratio
    final drawW = size.width * 0.45;
    final drawH = drawW * srcH / srcW;

    // Perfectly centered — equal space on all four sides
    final left = (size.width  - drawW) / 2;
    final top  = (size.height - drawH) / 2;
    final dst  = Rect.fromLTWH(left, top, drawW, drawH);

    for (int i = 0; i < visibleCount && i < images.length; i++) {
      canvas.drawImageRect(images[i], src, dst, paint);
    }
  }

  @override
  bool shouldRepaint(_HeartPainter old) =>
      old.visibleCount != visibleCount || old.images != images;
}

