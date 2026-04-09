import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../main.dart';
import '../models/ble_device.dart';
import '../widgets/shared_widgets.dart';
import 'discovery_screen.dart';
import 'settings_screen.dart';

// ── Dashboard Screen ──────────────────────────────────────────────────────────

class DashboardScreen extends StatefulWidget {
  final BleDevice device;

  const DashboardScreen({super.key, required this.device});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with TickerProviderStateMixin {
  // Mode: 'standard' | 'rgb'
  String _mode = 'standard';

  // Vehicle state (Standard mode)
  bool _running = true;
  bool _brake = false;
  bool _turnLeft = false;
  bool _turnRight = false;

  // RGB state
  double _brightness = 0.75;

  // Turn signal blink animation
  late final AnimationController _blinkController;
  late final Animation<double> _blinkAnim;

  // Mode toggle animation controller
  late final AnimationController _modeController;

  @override
  void initState() {
    super.initState();
    _blinkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..repeat(reverse: true);

    _blinkAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _blinkController, curve: Curves.easeInOut),
    );

    _modeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
  }

  @override
  void dispose() {
    _blinkController.dispose();
    _modeController.dispose();
    super.dispose();
  }

  void _setMode(String mode) {
    if (_mode == mode) return;
    setState(() => _mode = mode);
    if (mode == 'rgb') {
      _modeController.forward();
    } else {
      _modeController.reverse();
    }
  }

  void _addRecentColor(Color color) {
    if (_recentColors.first == color) return;
    setState(() {
      _recentColors.remove(color);
      _recentColors.insert(0, color);
      if (_recentColors.length > 5) _recentColors.removeLast();
    });
  }

  void _disconnect() {
    Navigator.of(context).pushAndRemoveUntil(
      PageRouteBuilder(
        pageBuilder: (ctx, animation, _) => const DiscoveryScreen(),
        transitionsBuilder: (ctx, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
        transitionDuration: const Duration(milliseconds: 300),
      ),
      (route) => false,
    );
  }

  // ── Build ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildConnectionBar(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),
                    _buildModeToggle(),
                    const SizedBox(height: 24),
                    if (_brake) _buildBrakeBanner(),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      switchInCurve: Curves.easeOut,
                      switchOutCurve: Curves.easeIn,
                      transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        child: child,
                      ),
                      child: _mode == 'standard'
                          ? _buildStandardPanel()
                          : _buildRgbPanel(),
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

  // ── Connection Bar ────────────────────────────────────────────────────────────

  Widget _buildConnectionBar() {
    return Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.outline, width: 1)),
      ),
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.spectralGreen,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'CONNECTED',
            style: GoogleFonts.spaceGrotesk(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: AppColors.spectralGreen,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(width: 12),
          Container(width: 1, height: 14, color: AppColors.outline),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              widget.device.name,
              style: GoogleFonts.spaceGrotesk(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
                letterSpacing: -0.1,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          RssiBars(rssi: widget.device.rssi),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
            child: const Icon(
              Icons.settings_outlined,
              color: AppColors.textSecondary,
              size: 18,
            ),
          ),
          const SizedBox(width: 14),
          GestureDetector(
            onTap: _showDisconnectDialog,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.crimson.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                    color: AppColors.crimson.withValues(alpha: 0.4), width: 1),
              ),
              child: Text(
                'DISC.',
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: AppColors.crimson,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showDisconnectDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.elevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Disconnect',
          style: GoogleFonts.spaceGrotesk(
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        content: Text(
          'Disconnect from ${widget.device.name}?',
          style: GoogleFonts.inter(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Cancel',
              style: GoogleFonts.inter(color: AppColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              _disconnect();
            },
            child: Text(
              'Disconnect',
              style: GoogleFonts.inter(color: AppColors.crimson),
            ),
          ),
        ],
      ),
    );
  }

  // ── Mode Toggle ───────────────────────────────────────────────────────────────

  Widget _buildModeToggle() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        height: 44,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.outline, width: 1),
        ),
        child: Row(
          children: [
            _modeTab('STANDARD', 'standard'),
            _modeTab('RGB MODE', 'rgb'),
          ],
        ),
      ),
    );
  }

  Widget _modeTab(String label, String value) {
    final isActive = _mode == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => _setMode(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: isActive ? AppColors.tailRed : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: GoogleFonts.spaceGrotesk(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isActive ? Colors.white : AppColors.textDisabled,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ),
    );
  }

  // ── Brake Banner ──────────────────────────────────────────────────────────────

  Widget _buildBrakeBanner() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.tailRed.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(10),
          border: const Border(
            left: BorderSide(color: AppColors.tailRed, width: 3),
            right: BorderSide(color: AppColors.outline, width: 1),
            top: BorderSide(color: AppColors.outline, width: 1),
            bottom: BorderSide(color: AppColors.outline, width: 1),
          ),
        ),
        child: Row(
          children: [
            const Icon(Icons.warning_amber_rounded,
                color: AppColors.tailRed, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'BRAKE ACTIVE',
                    style: GoogleFonts.spaceGrotesk(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.tailRed,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'RGB mode suspended — auto-resumes when released',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Standard Panel ────────────────────────────────────────────────────────────

  Widget _buildStandardPanel() {
    return Column(
      key: const ValueKey('standard'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              const SectionLabel('VEHICLE STATE'),
              const Spacer(),
              Text(
                'Tap to simulate',
                style: GoogleFonts.inter(
                  fontSize: 10,
                  color: AppColors.textDisabled,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: AppDivider(),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: SurfaceCard(
            child: Column(
              children: [
                _vehicleRow(
                  icon: Icons.lightbulb_outline_rounded,
                  label: 'Running Lights',
                  isActive: _running,
                  activeColor: AppColors.spectralGreen,
                  isFlashing: false,
                  onTap: () => setState(() => _running = !_running),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: AppDivider(),
                ),
                _vehicleRow(
                  icon: Icons.circle_outlined,
                  label: 'Brake',
                  isActive: _brake,
                  activeColor: AppColors.tailRed,
                  isFlashing: false,
                  onTap: () => setState(() => _brake = !_brake),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: AppDivider(),
                ),
                _vehicleRow(
                  icon: Icons.arrow_back_rounded,
                  label: 'Turn Left',
                  isActive: _turnLeft,
                  activeColor: AppColors.amberPulse,
                  isFlashing: _turnLeft,
                  onTap: () =>
                      setState(() => _turnLeft = !_turnLeft),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: AppDivider(),
                ),
                _vehicleRow(
                  icon: Icons.arrow_forward_rounded,
                  label: 'Turn Right',
                  isActive: _turnRight,
                  activeColor: AppColors.amberPulse,
                  isFlashing: _turnRight,
                  onTap: () =>
                      setState(() => _turnRight = !_turnRight),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _vehicleRow({
    required IconData icon,
    required String label,
    required bool isActive,
    required Color activeColor,
    required bool isFlashing,
    required VoidCallback onTap,
  }) {
    Widget statusIndicator;
    if (isFlashing && isActive) {
      statusIndicator = AnimatedBuilder(
        animation: _blinkAnim,
        builder: (context, child) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'FLASHING',
              style: GoogleFonts.spaceGrotesk(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: activeColor.withValues(alpha: _blinkAnim.value),
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: activeColor.withValues(alpha: _blinkAnim.value),
              ),
            ),
          ],
        ),
      );
    } else {
      statusIndicator = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            isActive ? 'ACTIVE' : 'OFF',
            style: GoogleFonts.spaceGrotesk(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: isActive ? activeColor : AppColors.textDisabled,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(width: 6),
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isActive ? activeColor : AppColors.textDisabled,
            ),
          ),
        ],
      );
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(icon,
                  color: isActive ? activeColor : AppColors.textDisabled,
                  size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: isActive
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                  ),
                ),
              ),
              statusIndicator,
            ],
          ),
        ),
      ),
    );
  }

  // ── RGB Panel ─────────────────────────────────────────────────────────────────

  Widget _buildRgbPanel() {
    return Column(
      key: const ValueKey('rgb'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Color picker
        _sectionHeader('COLOR'),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _ColorPicker(
            color: _hsvColor,
            onColorChanged: (c) {
              setState(() => _hsvColor = c);
              _addRecentColor(c.toColor());
            },
            recentColors: _recentColors,
            onRecentColorTap: (c) {
              final hsv = HSVColor.fromColor(c);
              setState(() => _hsvColor = hsv);
            },
          ),
        ),

        const SizedBox(height: 28),

        // Effects
        _sectionHeader('EFFECT'),
        const SizedBox(height: 12),
        SizedBox(
          height: 90,
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            scrollDirection: Axis.horizontal,
            itemCount: _effects.length,
            itemBuilder: (_, i) {
              final (id, icon, label) = _effects[i];
              return _EffectCard(
                icon: icon,
                label: label,
                isSelected: _selectedEffect == id,
                onTap: () => setState(() => _selectedEffect = id),
              );
            },
          ),
        ),

        const SizedBox(height: 28),

        // Zone selector
        _sectionHeader('ZONE'),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _ZoneSelector(
            selected: _selectedZone,
            onChanged: (z) => setState(() => _selectedZone = z),
          ),
        ),

        const SizedBox(height: 28),

        // Brightness
        _sectionHeader('BRIGHTNESS'),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _BrightnessSlider(
            value: _brightness,
            onChanged: (v) => setState(() => _brightness = v),
          ),
        ),
      ],
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          SectionLabel(title),
          const SizedBox(width: 12),
          Expanded(
            child: Container(height: 1, color: AppColors.outline),
          ),
        ],
      ),
    );
  }
}

// ── Color Picker ──────────────────────────────────────────────────────────────

class _ColorPicker extends StatefulWidget {
  final HSVColor color;
  final ValueChanged<HSVColor> onColorChanged;
  final List<Color> recentColors;
  final ValueChanged<Color> onRecentColorTap;

  const _ColorPicker({
    required this.color,
    required this.onColorChanged,
    required this.recentColors,
    required this.onRecentColorTap,
  });

  @override
  State<_ColorPicker> createState() => _ColorPickerState();
}

class _ColorPickerState extends State<_ColorPicker> {
  HSVColor get _color => widget.color;

  void _onSvTouch(Offset pos, double width, double height) {
    final s = (pos.dx / width).clamp(0.0, 1.0);
    final v = 1.0 - (pos.dy / height).clamp(0.0, 1.0);
    widget.onColorChanged(HSVColor.fromAHSV(1.0, _color.hue, s, v));
  }

  void _onHueTouch(Offset pos, double width) {
    final h = (pos.dx / width * 360).clamp(0.0, 360.0);
    widget.onColorChanged(
        HSVColor.fromAHSV(1.0, h, _color.saturation, _color.value));
  }

  @override
  Widget build(BuildContext context) {
    final currentColor = _color.toColor();
    final hexStr =
        '#${currentColor.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';

    return SurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // SV square
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              const height = 180.0;
              return SizedBox(
                height: height,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanStart: (d) => _onSvTouch(d.localPosition, width, height),
                    onPanUpdate: (d) =>
                        _onSvTouch(d.localPosition, width, height),
                    onTapDown: (d) => _onSvTouch(d.localPosition, width, height),
                    child: CustomPaint(
                      painter: _SvSquarePainter(
                        hue: _color.hue,
                        saturation: _color.saturation,
                        value: _color.value,
                      ),
                      size: Size(width, height),
                    ),
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 14),

          // Hue strip
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              const height = 22.0;
              return SizedBox(
                height: height,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onPanStart: (d) => _onHueTouch(d.localPosition, width),
                  onPanUpdate: (d) => _onHueTouch(d.localPosition, width),
                  onTapDown: (d) => _onHueTouch(d.localPosition, width),
                  child: CustomPaint(
                    painter: _HueStripPainter(hue: _color.hue),
                    size: Size(width, height),
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 16),

          // Color preview + hex
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: currentColor,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: AppColors.outline.withValues(alpha: 0.6)),
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hexStr,
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 14,
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'H:${_color.hue.round()}°  S:${(_color.saturation * 100).round()}%  V:${(_color.value * 100).round()}%',
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 10,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 14),
          const AppDivider(),
          const SizedBox(height: 14),

          // Recent colors
          Row(
            children: [
              Text(
                'RECENT',
                style: GoogleFonts.inter(
                  fontSize: 10,
                  color: AppColors.textDisabled,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(width: 14),
              ...widget.recentColors.map((c) {
                final isSelected = c.toARGB32() == currentColor.toARGB32();
                return GestureDetector(
                  onTap: () => widget.onRecentColorTap(c),
                  child: Container(
                    width: 28,
                    height: 28,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: c,
                      shape: BoxShape.circle,
                      border: isSelected
                          ? Border.all(color: Colors.white, width: 2)
                          : Border.all(
                              color: AppColors.outline.withValues(alpha: 0.6),
                              width: 1),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: c.withValues(alpha: 0.5),
                                blurRadius: 6,
                                spreadRadius: 1,
                              )
                            ]
                          : null,
                    ),
                  ),
                );
              }),
            ],
          ),
        ],
      ),
    );
  }
}

// ── SV Square Painter ─────────────────────────────────────────────────────────

class _SvSquarePainter extends CustomPainter {
  final double hue;
  final double saturation;
  final double value;

  const _SvSquarePainter({
    required this.hue,
    required this.saturation,
    required this.value,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final baseColor = HSVColor.fromAHSV(1, hue, 1, 1).toColor();

    // Saturation gradient: white → base hue
    final satPaint = Paint()
      ..shader = LinearGradient(
        colors: [Colors.white, baseColor],
      ).createShader(rect);
    canvas.drawRect(rect, satPaint);

    // Value gradient: transparent → black (top → bottom)
    final valPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.transparent, Colors.black],
      ).createShader(rect);
    canvas.drawRect(rect, valPaint);

    // Indicator
    final dx = saturation * size.width;
    final dy = (1 - value) * size.height;
    final center = Offset(dx, dy);

    canvas.drawCircle(
      center,
      10,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    canvas.drawCircle(
      center,
      10,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawCircle(
      center,
      7,
      Paint()..color = HSVColor.fromAHSV(1, hue, saturation, value).toColor(),
    );
  }

  @override
  bool shouldRepaint(_SvSquarePainter old) =>
      old.hue != hue ||
      old.saturation != saturation ||
      old.value != value;
}

// ── Hue Strip Painter ─────────────────────────────────────────────────────────

class _HueStripPainter extends CustomPainter {
  final double hue;

  const _HueStripPainter({required this.hue});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(4));

    // Rainbow gradient
    final colors = List.generate(
      13,
      (i) => HSVColor.fromAHSV(1, i * 30.0, 1, 1).toColor(),
    );
    final huePaint = Paint()
      ..shader = LinearGradient(colors: colors).createShader(rect);
    canvas.drawRRect(rrect, huePaint);

    // Indicator
    final x = (hue / 360) * size.width;
    final center = Offset(x, size.height / 2);
    final r = size.height / 2 + 2;

    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_HueStripPainter old) => old.hue != hue;
}

// ── Effect Card ───────────────────────────────────────────────────────────────

class _EffectCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _EffectCard({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 86,
        margin: const EdgeInsets.only(right: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.tailRed.withValues(alpha: 0.1)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.tailRed : AppColors.outline,
            width: 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 22,
              color: isSelected ? AppColors.tailRed : AppColors.textSecondary,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: GoogleFonts.spaceGrotesk(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: isSelected ? AppColors.tailRed : AppColors.textDisabled,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Zone Selector ─────────────────────────────────────────────────────────────

class _ZoneSelector extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onChanged;

  const _ZoneSelector({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    const zones = [
      ('left', Icons.chevron_left_rounded, 'LEFT'),
      ('all', Icons.density_medium_rounded, 'ALL'),
      ('right', Icons.chevron_right_rounded, 'RIGHT'),
    ];

    return SurfaceCard(
      child: Row(
        children: zones.map((zone) {
          final (id, icon, label) = zone;
          final isActive = selected == id;
          return Expanded(
            child: GestureDetector(
              onTap: () => onChanged(id),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: isActive
                      ? AppColors.tailRed.withValues(alpha: 0.1)
                      : Colors.transparent,
                  border: Border(
                    right: id != 'right'
                        ? const BorderSide(color: AppColors.outline, width: 1)
                        : BorderSide.none,
                  ),
                ),
                child: Column(
                  children: [
                    Icon(
                      icon,
                      size: 20,
                      color: isActive
                          ? AppColors.tailRed
                          : AppColors.textSecondary,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      label,
                      style: GoogleFonts.spaceGrotesk(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isActive
                            ? AppColors.tailRed
                            : AppColors.textDisabled,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ── Brightness Slider ─────────────────────────────────────────────────────────

class _BrightnessSlider extends StatelessWidget {
  final double value;
  final ValueChanged<double> onChanged;

  const _BrightnessSlider({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.wb_sunny_outlined,
                color: AppColors.textSecondary,
                size: 16,
              ),
              const Spacer(),
              Text(
                '${(value * 100).round()}%',
                style: GoogleFonts.jetBrainsMono(
                  fontSize: 13,
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderThemeData(
              trackHeight: 5,
              activeTrackColor: AppColors.tailRed,
              inactiveTrackColor: AppColors.outline,
              thumbColor: AppColors.tailRed,
              overlayColor: AppColors.tailRed.withValues(alpha: 0.12),
              thumbShape:
                  const RoundSliderThumbShape(enabledThumbRadius: 10),
              overlayShape:
                  const RoundSliderOverlayShape(overlayRadius: 20),
            ),
            child: Slider(
              value: value,
              onChanged: onChanged,
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: ['LOW', 'MED', 'HIGH', 'MAX'].map((label) {
              return GestureDetector(
                onTap: () {
                  final map = {
                    'LOW': 0.25,
                    'MED': 0.5,
                    'HIGH': 0.75,
                    'MAX': 1.0
                  };
                  onChanged(map[label]!);
                },
                child: Text(
                  label,
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDisabled,
                    letterSpacing: 0.5,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

// ignore: unused_element
double _degreesToRadians(double d) => d * math.pi / 180;
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    