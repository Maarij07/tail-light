import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../main.dart';
import '../models/ble_device.dart';
import '../widgets/shared_widgets.dart';
import 'connecting_screen.dart';
import 'settings_screen.dart';

class DiscoveryScreen extends StatefulWidget {
  const DiscoveryScreen({super.key});

  @override
  State<DiscoveryScreen> createState() => _DiscoveryScreenState();
}

class _DiscoveryScreenState extends State<DiscoveryScreen>
    with TickerProviderStateMixin {
  bool _isScanning = true;

  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnim;

  late final List<AnimationController> _tileControllers;
  late final List<Animation<double>> _tileAnims;

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _pulseAnim = Tween<double>(begin: 0.25, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _tileControllers = List.generate(
      mockDevices.length,
      (i) => AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 400),
      ),
    );

    _tileAnims = _tileControllers
        .map((c) => CurvedAnimation(parent: c, curve: Curves.easeOut))
        .toList();

    for (var i = 0; i < _tileControllers.length; i++) {
      Future.delayed(Duration(milliseconds: 100 + i * 100), () {
        if (mounted) _tileControllers[i].forward();
      });
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    for (final c in _tileControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _toggleScan() => setState(() => _isScanning = !_isScanning);

  void _connectTo(BleDevice device) {
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (ctx, animation, _) => ConnectingScreen(device: device),
        transitionsBuilder: (ctx, animation, _, child) {
          final slide = Tween<Offset>(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
          );
          return SlideTransition(position: slide, child: child);
        },
        transitionDuration: const Duration(milliseconds: 350),
      ),
    );
  }

  // ── Widgets ─────────────────────────────────────────────────────────────────

  Widget _scanStatusChip() {
    if (_isScanning) {
      return AnimatedBuilder(
        animation: _pulseAnim,
        builder: (context, child) => StatusChip(
          color: AppColors.neonFrost,
          label: 'SCANNING FOR DEVICES',
          dotOpacity: _pulseAnim.value,
        ),
      );
    }
    return const StatusChip(
      color: AppColors.spectralGreen,
      label: 'SCAN COMPLETE',
    );
  }

  Widget _deviceTile(BleDevice device, int index) {
    final dotColor =
        device.isKnown ? AppColors.spectralGreen : AppColors.neonFrost;

    return FadeTransition(
      opacity: _tileAnims[index],
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.15),
          end: Offset.zero,
        ).animate(_tileAnims[index]),
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.outline, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.white.withValues(alpha: 0.03),
                offset: const Offset(0, 1),
                blurRadius: 0,
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              splashColor: AppColors.tailRed.withValues(alpha: 0.05),
              highlightColor: AppColors.overlay.withValues(alpha: 0.5),
              onTap: () => _connectTo(device),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    // Status dot
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: dotColor,
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Device info
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            device.name,
                            style: GoogleFonts.spaceGrotesk(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textPrimary,
                              letterSpacing: -0.1,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Text(
                                device.address,
                                style: GoogleFonts.jetBrainsMono(
                                  fontSize: 10,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                '${device.rssi} dBm',
                                style: GoogleFonts.jetBrainsMono(
                                  fontSize: 10,
                                  color: AppColors.textDisabled,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // RSSI bars + connect button
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        RssiBars(rssi: device.rssi),
                        const SizedBox(height: 10),
                        GestureDetector(
                          onTap: () => _connectTo(device),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.tailRed,
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Text(
                              'CONNECT',
                              style: GoogleFonts.spaceGrotesk(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── Build ───────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ───────────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tail Light',
                          style: GoogleFonts.spaceGrotesk(
                            fontSize: 28,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Select a device to control',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Settings button
                  GestureDetector(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const SettingsScreen(),
                      ),
                    ),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.outline),
                      ),
                      child: const Icon(
                        Icons.tune_rounded,
                        color: AppColors.textSecondary,
                        size: 19,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ── Scan Status Chip ──────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _scanStatusChip(),
            ),

            const SizedBox(height: 28),

            // ── Section label ─────────────────────────────────────────────────
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: SectionLabel('NEARBY DEVICES'),
            ),
            const SizedBox(height: 10),
            const AppDivider(),
            const SizedBox(height: 14),

            // ── Device list ───────────────────────────────────────────────────
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: mockDevices.length,
                itemBuilder: (_, i) => _deviceTile(mockDevices[i], i),
              ),
            ),

            // ── Bottom action ─────────────────────────────────────────────────
            const AppDivider(),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: _isScanning
                    ? SecondaryButton(
                        key: const ValueKey('stop'),
                        label: 'STOP SCANNING',
                        onPressed: _toggleScan,
                      )
                    : PrimaryButton(
                        key: const ValueKey('scan'),
                        label: 'SCAN AGAIN',
                        icon: Icons.bluetooth_searching_rounded,
                        onPressed: _toggleScan,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
