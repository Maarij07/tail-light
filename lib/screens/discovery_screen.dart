import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:google_fonts/google_fonts.dart';

import '../main.dart';
import '../models/ble_device.dart';
import '../services/tail_light_ble_service.dart';
import '../services/tail_light_state_persistence.dart';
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
  final TailLightBleService _ble = TailLightBleService.instance;
  final TailLightStatePersistence _persistence =
      TailLightStatePersistence.instance;

  BluetoothAdapterState _adapterState = BluetoothAdapterState.unknown;
  bool _isScanning = false;
  bool _isAttemptingAutoReconnect = false;
  _DiscoveryIssue? _issue;
  List<BleDevice> _devices = const [];
  StreamSubscription<List<BleDevice>>? _scanResultsSub;
  StreamSubscription<bool>? _scanStateSub;
  StreamSubscription<BluetoothAdapterState>? _adapterStateSub;

  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnim;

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

    _adapterState = _ble.adapterStateNow;

    _scanResultsSub = _ble.scanResults.listen((devices) {
      if (!mounted) return;
      setState(() => _devices = devices);
    });
    _scanStateSub = _ble.isScanning.listen((isScanning) {
      if (!mounted) return;
      setState(() => _isScanning = isScanning);
    });
    _adapterStateSub = _ble.adapterState.listen((state) {
      if (!mounted) return;
      setState(() {
        _adapterState = state;
        if (state == BluetoothAdapterState.on &&
            _issue?.kind == _DiscoveryIssueKind.bluetoothOff) {
          _issue = null;
          _attemptAutoReconnect();
        }
      });
    });

    _attemptAutoReconnect();
  }

  @override
  void dispose() {
    _scanResultsSub?.cancel();
    _scanStateSub?.cancel();
    _adapterStateSub?.cancel();
    _ble.stopScan();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _attemptAutoReconnect() async {
    if (_isAttemptingAutoReconnect) return;

    _isAttemptingAutoReconnect = true;

    await _persistence.initialize();
    final cachedDevice = _persistence.getCachedDevice();

    if (cachedDevice == null || _adapterState != BluetoothAdapterState.on) {
      // No cached device or Bluetooth is off, proceed to normal scan
      if (mounted) {
        _isAttemptingAutoReconnect = false;
        _startScan();
      }
      return;
    }

    // Try to reconnect to cached device
    try {
      // Find the device in scan results
      final device = BleDevice(
        name: cachedDevice.name,
        address: cachedDevice.address,
        rssi: 0,
        isKnown: true,
      );

      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (ctx, animation, _) =>
              ConnectingScreen(device: device),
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
    } catch (error) {
      if (mounted) {
        _isAttemptingAutoReconnect = false;
        _startScan();
      }
    }
  }

  Future<void> _startScan() async {
    setState(() => _issue = null);

    final permissionGranted = await _ble.requestPermissions();
    if (!mounted) return;
    if (!permissionGranted) {
      setState(() {
        _issue = const _DiscoveryIssue(
          kind: _DiscoveryIssueKind.permissions,
          title: 'Bluetooth access is needed',
          message:
              'Allow Bluetooth permissions to find and connect to your Tail Light controller.',
        );
        _isScanning = false;
      });
      return;
    }

    if (_adapterState != BluetoothAdapterState.on) {
      setState(() {
        _issue = _bluetoothOffIssue();
        _isScanning = false;
      });
      return;
    }

    try {
      await _ble.startScan();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _issue = _mapScanIssue(error);
        _isScanning = false;
      });
    }
  }

  Future<void> _toggleScan() async {
    if (_isScanning) {
      await _ble.stopScan();
    } else {
      await _startScan();
    }
  }

  void _connectTo(BleDevice device) {
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (ctx, animation, _) => ConnectingScreen(device: device),
        transitionsBuilder: (ctx, animation, _, child) {
          final slide =
              Tween<Offset>(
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
    if (_issue?.kind == _DiscoveryIssueKind.bluetoothOff) {
      return const StatusChip(
        color: AppColors.amberPulse,
        label: 'BLUETOOTH OFF',
      );
    }
    if (_issue != null) {
      return const StatusChip(color: AppColors.crimson, label: 'ACTION NEEDED');
    }
    return const StatusChip(
      color: AppColors.spectralGreen,
      label: 'SCAN COMPLETE',
    );
  }

  Widget _deviceTile(BleDevice device, int index) {
    final dotColor = device.isKnown
        ? AppColors.spectralGreen
        : AppColors.neonFrost;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 240 + index * 40),
      curve: Curves.easeOut,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 10 * (1 - value)),
            child: child,
          ),
        );
      },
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
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
    );
  }

  Widget _emptyState() {
    final issue = _issue;
    final title = issue?.title ?? 'No Tail Light found';
    final body =
        issue?.message ??
        'Make sure the firmware is powered and advertising as Tail Light.';
    final icon = issue?.kind == _DiscoveryIssueKind.bluetoothOff
        ? Icons.bluetooth_disabled_rounded
        : issue == null
        ? Icons.bluetooth_searching_rounded
        : Icons.error_outline_rounded;
    final iconColor = issue?.kind == _DiscoveryIssueKind.bluetoothOff
        ? AppColors.amberPulse
        : issue == null
        ? AppColors.neonFrost
        : AppColors.crimson;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: SurfaceCard(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: iconColor, size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.spaceGrotesk(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    body,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      height: 1.35,
                    ),
                  ),
                  if (issue != null) ...[
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child:
                          issue.kind == _DiscoveryIssueKind.bluetoothOff &&
                              _ble.canRequestBluetoothEnable
                          ? PrimaryButton(
                              label: 'TURN ON BLUETOOTH',
                              icon: Icons.bluetooth_rounded,
                              onPressed: _turnOnBluetooth,
                            )
                          : SecondaryButton(
                              label: 'TRY AGAIN',
                              onPressed: _startScan,
                            ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  _DiscoveryIssue _bluetoothOffIssue() {
    return _DiscoveryIssue(
      kind: _DiscoveryIssueKind.bluetoothOff,
      title: 'Turn on Bluetooth to continue',
      message: _ble.canRequestBluetoothEnable
          ? 'Bluetooth is off on this device. Turn it on to scan for your Tail Light controller.'
          : 'Bluetooth is off on this device. Turn it on in Settings, then return here and scan again.',
    );
  }

  _DiscoveryIssue _mapScanIssue(Object error) {
    final message = error.toString();

    if (message.contains('Bluetooth must be turned on') ||
        _adapterState != BluetoothAdapterState.on) {
      return _bluetoothOffIssue();
    }

    return const _DiscoveryIssue(
      kind: _DiscoveryIssueKind.generic,
      title: 'Unable to scan right now',
      message:
          'The app could not start Bluetooth scanning. Please check your device settings and try again.',
    );
  }

  Future<void> _turnOnBluetooth() async {
    try {
      await _ble.requestBluetoothEnable();
      if (!mounted) return;
      await _startScan();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _issue = const _DiscoveryIssue(
          kind: _DiscoveryIssueKind.bluetoothOff,
          title: 'Bluetooth is still off',
          message: 'Turn on Bluetooth on your device, then try scanning again.',
        );
      });
    }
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
                      MaterialPageRoute(builder: (_) => const SettingsScreen()),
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
              child: _devices.isEmpty
                  ? _emptyState()
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: _devices.length,
                      itemBuilder: (_, i) => _deviceTile(_devices[i], i),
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

enum _DiscoveryIssueKind { bluetoothOff, permissions, generic }

class _DiscoveryIssue {
  final _DiscoveryIssueKind kind;
  final String title;
  final String message;

  const _DiscoveryIssue({
    required this.kind,
    required this.title,
    required this.message,
  });
}
