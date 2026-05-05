import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../main.dart';
import '../models/ble_device.dart';
import '../services/tail_light_ble_service.dart';
import '../widgets/shared_widgets.dart';
import 'dashboard_screen.dart';

class ConnectingScreen extends StatefulWidget {
  final BleDevice device;

  const ConnectingScreen({super.key, required this.device});

  @override
  State<ConnectingScreen> createState() => _ConnectingScreenState();
}

class _ConnectingScreenState extends State<ConnectingScreen>
    with TickerProviderStateMixin {
  // 0 = pending, 1 = active, 2 = done
  final List<int> _stepStates = [1, 0, 0];
  bool _done = false;
  bool _hasError = false;
  String? _errorMessage;

  late final AnimationController _spinController;

  static const _steps = [
    'Establishing connection',
    'Discovering GATT services',
    'Enabling BLE mode',
  ];

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat();

    _runSteps();
  }

  Future<void> _runSteps() async {
    try {
      await TailLightBleService.instance.connect(
        widget.device,
        onPhase: (phase) {
          if (!mounted) return;
          setState(() {
            switch (phase) {
              case TailLightConnectionPhase.connecting:
                _stepStates[0] = 1;
                _stepStates[1] = 0;
                _stepStates[2] = 0;
                break;
              case TailLightConnectionPhase.discoveringServices:
                _stepStates[0] = 2;
                _stepStates[1] = 1;
                _stepStates[2] = 0;
                break;
              case TailLightConnectionPhase.ready:
                _stepStates[0] = 2;
                _stepStates[1] = 2;
                _stepStates[2] = 2;
                break;
            }
          });
        },
      );

      if (!mounted) return;
      setState(() => _done = true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        final activeIndex = _stepStates.indexOf(1);
        if (activeIndex >= 0) {
          _stepStates[activeIndex] = 0;
        }
        _hasError = true;
        _errorMessage = error.toString();
      });
    }
  }

  void _openDashboard() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (ctx, animation, _) =>
            DashboardScreen(device: widget.device, initialBleModeEnabled: true),
        transitionsBuilder: (ctx, animation, _, child) {
          final fade = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOut,
          );
          return FadeTransition(opacity: fade, child: child);
        },
        transitionDuration: const Duration(milliseconds: 350),
      ),
    );
  }

  void _retry() {
    setState(() {
      _stepStates[0] = 1;
      _stepStates[1] = 0;
      _stepStates[2] = 0;
      _done = false;
      _hasError = false;
      _errorMessage = null;
    });
    _runSteps();
  }

  @override
  void dispose() {
    _spinController.dispose();
    super.dispose();
  }

  // ── Widgets ─────────────────────────────────────────────────────────────────

  Widget _stepRow(int index) {
    final state = _stepStates[index];
    final label = _steps[index];

    Widget indicator;
    Color labelColor;

    switch (state) {
      case 2: // done
        indicator = Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.spectralGreen.withValues(alpha: 0.15),
            border: Border.all(
              color: AppColors.spectralGreen.withValues(alpha: 0.6),
              width: 1,
            ),
          ),
          child: const Icon(
            Icons.check_rounded,
            size: 14,
            color: AppColors.spectralGreen,
          ),
        );
        labelColor = AppColors.textPrimary;
        break;
      case 1: // active
        indicator = SizedBox(
          width: 28,
          height: 28,
          child: RotationTransition(
            turns: _spinController,
            child: CustomPaint(painter: _ArcPainter()),
          ),
        );
        labelColor = AppColors.textPrimary;
        break;
      default: // pending
        indicator = Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.outline, width: 1),
          ),
          child: Center(
            child: Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.textDisabled,
              ),
            ),
          ),
        );
        labelColor = AppColors.textDisabled;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          indicator,
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: labelColor,
                    letterSpacing: -0.1,
                  ),
                ),
                if (state == 1)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      'In progress…',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: AppColors.neonFrost,
                      ),
                    ),
                  ),
                if (state == 2)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      'Complete',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: AppColors.spectralGreen,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepConnector(int fromIndex) {
    final fromDone = _stepStates[fromIndex] == 2;
    return Row(
      children: [
        const SizedBox(width: 14),
        Container(
          width: 1,
          height: 20,
          color: fromDone
              ? AppColors.spectralGreen.withValues(alpha: 0.4)
              : AppColors.outline,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ──────────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.outline),
                      ),
                      child: const Icon(
                        Icons.arrow_back_rounded,
                        color: AppColors.textSecondary,
                        size: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Text(
                    'Connecting',
                    style: GoogleFonts.spaceGrotesk(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
                ],
              ),
            ),

            // ── Main content ─────────────────────────────────────────────────
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Device info card
                    SurfaceCard(
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppColors.neonFrost.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppColors.neonFrost.withValues(
                                  alpha: 0.3,
                                ),
                              ),
                            ),
                            child: const Icon(
                              Icons.bluetooth_rounded,
                              color: AppColors.neonFrost,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.device.name,
                                  style: GoogleFonts.spaceGrotesk(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  widget.device.address,
                                  style: GoogleFonts.jetBrainsMono(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          RssiBars(rssi: widget.device.rssi),
                        ],
                      ),
                    ),

                    const SizedBox(height: 36),

                    // Steps
                    Text(
                      'CONNECTION PROGRESS',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 20),

                    _stepRow(0),
                    _stepConnector(0),
                    _stepRow(1),
                    _stepConnector(1),
                    _stepRow(2),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 18),
                      Text(
                        _errorMessage!,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: AppColors.crimson,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // ── Bottom action ─────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: _done
                    ? PrimaryButton(
                        key: const ValueKey('open'),
                        label: 'OPEN DASHBOARD',
                        icon: Icons.arrow_forward_rounded,
                        onPressed: _openDashboard,
                      )
                    : _hasError
                    ? PrimaryButton(
                        key: const ValueKey('retry'),
                        label: 'RETRY CONNECTION',
                        icon: Icons.refresh_rounded,
                        onPressed: _retry,
                      )
                    : SecondaryButton(
                        key: const ValueKey('wait'),
                        label: 'CONNECTING…',
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Spinning arc painter ───────────────────────────────────────────────────────

class _ArcPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 2;

    // Track
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = AppColors.neonFrost.withValues(alpha: 0.15)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Arc
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -1.57, // start at top
      2.2, // arc length
      false,
      Paint()
        ..color = AppColors.neonFrost
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_ArcPainter old) => false;
}
