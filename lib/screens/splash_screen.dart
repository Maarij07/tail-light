import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../main.dart';
import '../models/ble_device.dart';
import '../services/tail_light_ble_service.dart';
import '../services/tail_light_state_persistence.dart';
import 'dashboard_screen.dart';
import 'discovery_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _logoController;
  late final AnimationController _textController;
  late final AnimationController _glowController;

  late final Animation<double> _logoScale;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _textOpacity;
  late final Animation<Offset> _textSlide;
  late final Animation<double> _glowRadius;

  int _dotsCount = 0;
  bool _navigating = false;

  @override
  void initState() {
    super.initState();

    // Logo entrance
    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _logoScale = Tween<double>(begin: 0.72, end: 1.0).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.easeOutCubic),
    );
    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.easeOut),
    );

    // Text entrance (delayed)
    _textController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _textOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _textController, curve: Curves.easeOut),
    );
    _textSlide = Tween<Offset>(
      begin: const Offset(0, 0.25),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _textController, curve: Curves.easeOut));

    // Glow pulse
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _glowRadius = Tween<double>(begin: 18.0, end: 38.0).animate(
      CurvedAnimation(parent: _glowController, curve: Curves.easeInOut),
    );

    _startSequence();
  }

  Future<void> _startSequence() async {
    await Future.delayed(const Duration(milliseconds: 200));
    _logoController.forward();

    await Future.delayed(const Duration(milliseconds: 500));
    _textController.forward();
    _glowController.repeat(reverse: true);

    // Animate dots
    for (var i = 0; i < 8; i++) {
      await Future.delayed(const Duration(milliseconds: 300));
      if (mounted) setState(() => _dotsCount = (i % 3) + 1);
    }

    await Future.delayed(const Duration(milliseconds: 400));
    if (mounted) _navigate();
  }

  Future<void> _navigate() async {
    if (_navigating) return;
    _navigating = true;

    // Check if already connected
    final ble = TailLightBleService.instance;
    final persistence = TailLightStatePersistence.instance;

    // If device is already connected, navigate to dashboard
    if (ble.connectedDevice != null) {
      final cachedDevice = persistence.getCachedDevice();
      if (cachedDevice != null && mounted) {
        final device = BleDevice(
          name: cachedDevice.name,
          address: cachedDevice.address,
          rssi: 0,
          isKnown: true,
          bluetoothDevice: ble.connectedDevice,
        );
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (ctx, animation, _) => DashboardScreen(
              device: device,
              initialBleModeEnabled: false,
            ),
            transitionsBuilder: (ctx, animation, _, child) {
              return FadeTransition(
                opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
                child: child,
              );
            },
            transitionDuration: const Duration(milliseconds: 400),
          ),
        );
        return;
      }
    }

    // Otherwise navigate to discovery screen
    if (mounted) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (ctx, animation, _) => const DiscoveryScreen(),
          transitionsBuilder: (ctx, animation, _, child) {
            return FadeTransition(
              opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
              child: child,
            );
          },
          transitionDuration: const Duration(milliseconds: 400),
        ),
      );
    }
  }

  @override
  void dispose() {
    _logoController.dispose();
    _textController.dispose();
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // ── Main content — centered ─────────────────────────────────────
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Logo
                    FadeTransition(
                      opacity: _logoOpacity,
                      child: ScaleTransition(
                        scale: _logoScale,
                        child: _LogoMark(glowAnim: _glowRadius),
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Title + subtitle
                    FadeTransition(
                      opacity: _textOpacity,
                      child: SlideTransition(
                        position: _textSlide,
                        child: Column(
                          children: [
                            Text(
                              'TAIL LIGHT',
                              style: GoogleFonts.spaceGrotesk(
                                fontSize: 28,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                                letterSpacing: 6,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'by MachaDev',
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── Bottom status ───────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
              child: FadeTransition(
                opacity: _textOpacity,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'INITIALIZING BLE',
                      style: GoogleFonts.spaceGrotesk(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textDisabled,
                        letterSpacing: 1.5,
                      ),
                    ),
                    Text(
                      '.' * _dotsCount,
                      style: GoogleFonts.spaceGrotesk(
                        fontSize: 10,
                        color: AppColors.neonFrost,
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Logo Mark ─────────────────────────────────────────────────────────────────

class _LogoMark extends StatelessWidget {
  final Animation<double> glowAnim;

  const _LogoMark({required this.glowAnim});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: glowAnim,
      builder: (context, child) {
        return Stack(
          alignment: Alignment.center,
          children: [
            // Outer glow ring
            Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.tailRed.withValues(alpha: 0.22),
                    blurRadius: glowAnim.value,
                    spreadRadius: glowAnim.value * 0.4,
                  ),
                ],
              ),
            ),
            // Outer ring
            Container(
              width: 104,
              height: 104,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.tailRed.withValues(alpha: 0.25),
                  width: 1,
                ),
              ),
            ),
            // Inner circle
            Container(
              width: 78,
              height: 78,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.tailRed.withValues(alpha: 0.1),
                border: Border.all(
                  color: AppColors.tailRed.withValues(alpha: 0.7),
                  width: 1.5,
                ),
              ),
            ),
            // "TL" wordmark
            Text(
              'TL',
              style: GoogleFonts.spaceGrotesk(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: AppColors.tailRed,
                letterSpacing: 2,
              ),
            ),
          ],
        );
      },
    );
  }
}
