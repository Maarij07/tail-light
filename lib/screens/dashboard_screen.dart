import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../main.dart';
import '../models/ble_device.dart';
import '../models/tail_light_animation.dart';
import '../services/tail_light_ble_service.dart';
import '../services/tail_light_state_persistence.dart';
import '../widgets/shared_widgets.dart';
import 'discovery_screen.dart';
import 'settings_screen.dart';

class _NamedColorPreset {
  final String label;
  final String firmwareName;
  final Color previewColor;
  final double whiteMix;

  const _NamedColorPreset({
    required this.label,
    required this.firmwareName,
    required this.previewColor,
    this.whiteMix = 0,
  });
}

const List<_NamedColorPreset> _namedColorPresets = [
  _NamedColorPreset(
    label: 'Red',
    firmwareName: 'RED',
    previewColor: Color(0xFFFF3B30),
  ),
  _NamedColorPreset(
    label: 'Green',
    firmwareName: 'GREEN',
    previewColor: Color(0xFF34C759),
  ),
  _NamedColorPreset(
    label: 'Blue',
    firmwareName: 'BLUE',
    previewColor: Color(0xFF0A84FF),
  ),
  _NamedColorPreset(
    label: 'White',
    firmwareName: 'WHITE',
    previewColor: Color(0xFFF2F5FF),
    whiteMix: 1,
  ),
  _NamedColorPreset(
    label: 'Warm White',
    firmwareName: 'WARMWHITE',
    previewColor: Color(0xFFFFE2B8),
    whiteMix: 1,
  ),
  _NamedColorPreset(
    label: 'Amber',
    firmwareName: 'AMBER',
    previewColor: Color(0xFFFFB000),
  ),
  _NamedColorPreset(
    label: 'Orange',
    firmwareName: 'ORANGE',
    previewColor: Color(0xFFFF7A00),
  ),
  _NamedColorPreset(
    label: 'Yellow',
    firmwareName: 'YELLOW',
    previewColor: Color(0xFFFFE600),
  ),
  _NamedColorPreset(
    label: 'Purple',
    firmwareName: 'PURPLE',
    previewColor: Color(0xFF9B59FF),
  ),
  _NamedColorPreset(
    label: 'Pink',
    firmwareName: 'PINK',
    previewColor: Color(0xFFFF5DA2),
  ),
  _NamedColorPreset(
    label: 'Magenta',
    firmwareName: 'MAGENTA',
    previewColor: Color(0xFFFF00B8),
  ),
  _NamedColorPreset(
    label: 'Cyan',
    firmwareName: 'CYAN',
    previewColor: Color(0xFF39E7FF),
  ),
  _NamedColorPreset(
    label: 'Ice Blue',
    firmwareName: 'ICEBLUE',
    previewColor: Color(0xFFA6F2FF),
    whiteMix: 0.25,
  ),
  _NamedColorPreset(
    label: 'Off',
    firmwareName: 'OFF',
    previewColor: Color(0xFF09090F),
  ),
];

const int _defaultBleAnimationId = 1;

class DashboardScreen extends StatefulWidget {
  final BleDevice device;
  final bool initialBleModeEnabled;

  const DashboardScreen({
    super.key,
    required this.device,
    this.initialBleModeEnabled = false,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin {
  final TailLightBleService _ble = TailLightBleService.instance;
  final TailLightStatePersistence _persistence =
      TailLightStatePersistence.instance;

  String _mode = 'standard';
  TailLightRunningMode _runningMode = TailLightRunningMode.all;

  bool _bleModeEnabled = false;
  bool _isSendingCommand = false;
  bool _isDisconnected = false;
  String? _commandError;
  int? _selectedAnimationId;
  String? _activeNamedPreset;

  HSVColor _hsvColor = HSVColor.fromAHSV(1.0, 345, 0.82, 1.0);
  double _whiteChannel = 0;
  final List<Color> _recentColors = [
    AppColors.tailRed,
    AppColors.amberPulse,
    AppColors.neonFrost,
    AppColors.spectralGreen,
    Colors.white,
  ];

  late final AnimationController _blinkController;
  Timer? _colorSyncDebounce;
  StreamSubscription<TailLightConnectionState>? _connectionStateSub;

  @override
  void initState() {
    super.initState();
    _bleModeEnabled = widget.initialBleModeEnabled;
    _blinkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..repeat(reverse: true);

    _initializePersistedState();
    _listenToConnectionState();
  }

  Future<void> _initializePersistedState() async {
    await _persistence.initialize();

    if (!mounted) return;

    // Cache the connected device
    await _persistence.setCachedDevice(
      address: widget.device.address,
      name: widget.device.name,
    );

    final savedAnimationId = _persistence.getSelectedAnimationId();
    final savedColor = _persistence.getSelectedColor();
    final savedBleMode = _persistence.getBleModeEnabled();

    setState(() {
      if (savedAnimationId != null) {
        _selectedAnimationId = savedAnimationId;
      }
      if (savedColor != null) {
        _hsvColor = HSVColor.fromColor(Color.fromARGB(
          255,
          savedColor.red,
          savedColor.green,
          savedColor.blue,
        ));
        _whiteChannel = savedColor.white / 255.0;
      }
      if (savedBleMode && widget.initialBleModeEnabled) {
        _bleModeEnabled = true;
      }
    });

    // Load device-specific running mode
    final deviceRunningMode =
        _persistence.getSelectedRunningMode(widget.device.address);
    if (deviceRunningMode != null && mounted) {
      setState(() {
        _runningMode = deviceRunningMode;
      });
    }
  }

  void _listenToConnectionState() {
    _connectionStateSub?.cancel();
    _connectionStateSub =
        _ble.connectionState.listen((state) {
      if (!mounted) return;
      
      if (state == TailLightConnectionState.disconnected) {
        setState(() {
          _isDisconnected = true;
          _bleModeEnabled = false;
        });
        _showDisconnectNotification();
      } else if (state == TailLightConnectionState.connected) {
        setState(() {
          _isDisconnected = false;
        });
      }
    });
  }

  void _showDisconnectNotification() {
    if (!mounted || _isDisconnected == false) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.crimson.withValues(alpha: 0.9),
        duration: const Duration(seconds: 5),
        content: Text(
          'Connection lost. Returning to device list...',
          style: GoogleFonts.inter(color: Colors.white),
        ),
        action: SnackBarAction(
          label: 'RECONNECT',
          textColor: Colors.white,
          onPressed: () => _attemptReconnect(),
        ),
      ),
    );

    Future.delayed(const Duration(seconds: 6), () {
      if (mounted && _isDisconnected) {
        Navigator.of(context).pushAndRemoveUntil(
          PageRouteBuilder(
            pageBuilder: (ctx, animation, _) => const DiscoveryScreen(),
            transitionsBuilder: (ctx, animation, _, child) =>
                FadeTransition(
                  opacity: CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOut,
                  ),
                  child: child,
                ),
            transitionDuration: const Duration(milliseconds: 300),
          ),
          (route) => false,
        );
      }
    });
  }

  Future<void> _attemptReconnect() async {
    try {
      setState(() => _isSendingCommand = true);

      await _ble.connect(widget.device);

      if (!mounted) return;

      await _ble.setBleMode(true);
      final savedColor = _persistence.getSelectedColor();
      final savedAnimationId = _persistence.getSelectedAnimationId();

      if (savedColor != null) {
        await _ble.sendCustomColor(
          red: savedColor.red,
          green: savedColor.green,
          blue: savedColor.blue,
          white: savedColor.white,
        );
      }

      if (savedAnimationId != null) {
        await _ble.sendAnimation(savedAnimationId);
      }

      // Load and restore device-specific running mode
      final deviceRunningMode =
          _persistence.getSelectedRunningMode(widget.device.address);
      if (deviceRunningMode != null) {
        await _ble.setRunningMode(deviceRunningMode);
      }

      if (mounted) {
        setState(() {
          _isDisconnected = false;
          _isSendingCommand = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.spectralGreen.withValues(alpha: 0.9),
            duration: const Duration(seconds: 2),
            content: Text(
              'Reconnected successfully!',
              style: GoogleFonts.inter(color: Colors.white),
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        setState(() => _isSendingCommand = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.crimson.withValues(alpha: 0.9),
            duration: const Duration(seconds: 3),
            content: Text(
              'Reconnection failed: $error',
              style: GoogleFonts.inter(color: Colors.white),
            ),
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _colorSyncDebounce?.cancel();
    _connectionStateSub?.cancel();
    _blinkController.dispose();
    super.dispose();
  }

  Future<void> _setMode(String mode) async {
    if (_mode == mode || _isSendingCommand) {
      return;
    }

    if (mode != 'standard') {
      final enabled = await _ensureBleModeEnabled();
      if (!enabled || !mounted) {
        return;
      }
    }

    setState(() {
      _mode = mode;
      _commandError = null;
    });
  }

  Future<bool> _ensureBleModeEnabled() async {
    if (_bleModeEnabled) {
      return true;
    }
    return _setBleMode(true);
  }

  Future<bool> _setBleMode(bool enabled) {
    return _runBleAction(
      action: () => _ble.setBleMode(enabled),
      fallbackMessage: enabled
          ? 'Unable to enable BLE mode right now.'
          : 'Unable to disable BLE mode right now.',
      onSuccess: () {
        _bleModeEnabled = enabled;
        _persistence.setBleModeEnabled(enabled);
        if (!enabled) {
          _colorSyncDebounce?.cancel();
        }
      },
    );
  }

  Future<void> _selectAnimation(TailLightAnimation animation) async {
    if (_isSendingCommand) {
      return;
    }

    final enabled = await _ensureBleModeEnabled();
    if (!enabled) {
      return;
    }

    await _runBleAction(
      action: () => _ble.sendAnimation(animation.id),
      fallbackMessage: 'Unable to start ${animation.name}.',
      onSuccess: () {
        _selectedAnimationId = animation.id;
        _persistence.setSelectedAnimationId(animation.id);
      },
    );
  }

  Future<void> _setRunningMode(TailLightRunningMode mode) async {
    if (_isSendingCommand || _runningMode == mode) {
      return;
    }

    await _runBleAction(
      action: () => _ble.setRunningMode(mode),
      fallbackMessage: 'Unable to update the running-light mode.',
      onSuccess: () {
        _runningMode = mode;
        _persistence.setSelectedRunningMode(mode, widget.device.address);
        _bleModeEnabled = false;
        _colorSyncDebounce?.cancel();
      },
    );
  }

  void _onCustomColorChanged(HSVColor color) {
    setState(() {
      _hsvColor = color;
      _activeNamedPreset = null;
      _addRecentColor(color.toColor());
    });
    _scheduleCustomColorSync();
  }

  void _onRecentColorTap(Color color) {
    setState(() {
      _hsvColor = HSVColor.fromColor(color);
      _activeNamedPreset = null;
      _addRecentColor(color);
    });
    _scheduleCustomColorSync();
  }

  void _onWhiteChannelChanged(double value) {
    setState(() {
      _whiteChannel = value;
      _activeNamedPreset = null;
    });
    _scheduleCustomColorSync();
  }

  void _scheduleCustomColorSync() {
    _colorSyncDebounce?.cancel();
    _colorSyncDebounce = Timer(const Duration(milliseconds: 120), () {
      _sendCurrentCustomColor();
    });
  }

  Future<void> _sendCurrentCustomColor() async {
    if (!_bleModeEnabled || _isSendingCommand) {
      return;
    }

    final enabled = await _ensureBleModeEnabled();
    if (!enabled) {
      return;
    }

    final color = _hsvColor.toColor();
    final white = (_whiteChannel * 255).round().clamp(0, 255);
    final playbackAnimationId = _selectedAnimationId ?? _defaultBleAnimationId;
    final shouldResumeAnimation = (
      (color.r * 255).round() > 0 ||
      (color.g * 255).round() > 0 ||
      (color.b * 255).round() > 0 ||
      white > 0
    );

    await _runBleAction(
      action: () async {
        await _ble.sendCustomColor(
          red: (color.r * 255).round().clamp(0, 255),
          green: (color.g * 255).round().clamp(0, 255),
          blue: (color.b * 255).round().clamp(0, 255),
          white: white,
        );
        if (shouldResumeAnimation) {
          await _ble.sendAnimation(playbackAnimationId);
        }
      },
      fallbackMessage: 'Unable to apply the selected RGBW color.',
      onSuccess: () {
        _selectedAnimationId ??= playbackAnimationId;
        _persistence.setSelectedColor(
          red: (color.r * 255).round().clamp(0, 255),
          green: (color.g * 255).round().clamp(0, 255),
          blue: (color.b * 255).round().clamp(0, 255),
          white: white,
        );
        _persistence.setSelectedAnimationId(_selectedAnimationId);
      },
    );
  }

  Future<void> _selectNamedPreset(_NamedColorPreset preset) async {
    if (_isSendingCommand) {
      return;
    }

    final enabled = await _ensureBleModeEnabled();
    if (!enabled) {
      return;
    }

    await _runBleAction(
      action: () async {
        await _ble.sendNamedColor(preset.firmwareName);
        final playbackAnimationId =
            _selectedAnimationId ?? _defaultBleAnimationId;
        final shouldResumeAnimation = preset.firmwareName != 'OFF';
        if (shouldResumeAnimation) {
          await _ble.sendAnimation(playbackAnimationId);
        }
      },
      fallbackMessage: 'Unable to apply ${preset.label}.',
      onSuccess: () {
        _activeNamedPreset = preset.firmwareName;
        _hsvColor = HSVColor.fromColor(preset.previewColor);
        _whiteChannel = preset.whiteMix;
        if (preset.firmwareName != 'OFF') {
          _selectedAnimationId ??= _defaultBleAnimationId;
        }
        _addRecentColor(preset.previewColor);
        _persistence.setSelectedColor(
          red: (preset.previewColor.r * 255).round().clamp(0, 255),
          green: (preset.previewColor.g * 255).round().clamp(0, 255),
          blue: (preset.previewColor.b * 255).round().clamp(0, 255),
          white: (preset.whiteMix * 255).round().clamp(0, 255),
        );
        _persistence.setSelectedAnimationId(_selectedAnimationId);
      },
    );
  }

  Future<bool> _runBleAction({
    required Future<void> Function() action,
    required String fallbackMessage,
    VoidCallback? onSuccess,
  }) async {
    if (_isSendingCommand) {
      return false;
    }

    setState(() {
      _isSendingCommand = true;
      _commandError = null;
    });

    try {
      await action();
      if (!mounted) {
        return true;
      }
      setState(() {
        onSuccess?.call();
      });
      return true;
    } catch (error) {
      if (!mounted) {
        return false;
      }
      setState(() {
        _commandError = _friendlyCommandError(error, fallbackMessage);
      });
      return false;
    } finally {
      if (mounted) {
        setState(() {
          _isSendingCommand = false;
        });
      }
    }
  }

  String _friendlyCommandError(Object error, String fallbackMessage) {
    final detail = error.toString().replaceFirst('Exception: ', '').trim();
    if (detail.isEmpty || detail == 'null') {
      return fallbackMessage;
    }
    return detail;
  }

  void _addRecentColor(Color color) {
    if (_recentColors.isNotEmpty &&
        _recentColors.first.toARGB32() == color.toARGB32()) {
      return;
    }

    _recentColors.removeWhere((c) => c.toARGB32() == color.toARGB32());
    _recentColors.insert(0, color);
    if (_recentColors.length > 5) {
      _recentColors.removeLast();
    }
  }

  Future<void> _disconnect() async {
    await _ble.disconnect();
    await _persistence.clearCachedDevice();
    if (!mounted) {
      return;
    }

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
                    if (_commandError != null) _buildCommandErrorCard(),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      switchInCurve: Curves.easeOut,
                      switchOutCurve: Curves.easeIn,
                      transitionBuilder: (child, animation) =>
                          FadeTransition(opacity: animation, child: child),
                      child: switch (_mode) {
                        'rgb' => _buildRgbPanel(),
                        'animations' => _buildAnimationsPanel(),
                        _ => _buildStandardPanel(),
                      },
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

  Widget _buildConnectionBar() {
    return Container(
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.outline, width: 1)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              widget.device.name,
              style: GoogleFonts.spaceGrotesk(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 12),
          _PowerToggle(
            isOn: _bleModeEnabled,
            isBusy: _isSendingCommand,
            onChanged: _setBleMode,
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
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
                  color: AppColors.crimson.withValues(alpha: 0.4),
                  width: 1,
                ),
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
      builder: (dialogContext) => AlertDialog(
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
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(
              'Cancel',
              style: GoogleFonts.inter(color: AppColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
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
            _modeTab('RGB', 'rgb'),
            _modeTab('ANIMS', 'animations'),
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
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: isActive ? Colors.white : AppColors.textDisabled,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCommandErrorCard() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.crimson.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: AppColors.crimson.withValues(alpha: 0.35),
            width: 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: AppColors.crimson,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _commandError!,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: AppColors.textPrimary,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStandardPanel() {
    return Column(
      key: const ValueKey('standard'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('STANDARD REMOTE'),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _RunningModeRemoteCard(
            mode: _runningMode,
            isBusy: _isSendingCommand,
            onModeSelected: _setRunningMode,
          ),
        ),
      ],
    );
  }

  Widget _buildRgbPanel() {
    return Column(
      key: const ValueKey('rgb'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('COLOR'),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _ColorPicker(
            color: _hsvColor,
            onColorChanged: _onCustomColorChanged,
            recentColors: _recentColors,
            onRecentColorTap: _onRecentColorTap,
          ),
        ),
        const SizedBox(height: 28),
        _sectionHeader('PRESETS'),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _NamedPresetGrid(
            presets: _namedColorPresets,
            activeFirmwareName: _activeNamedPreset,
            onTap: _selectNamedPreset,
            isBusy: _isSendingCommand,
          ),
        ),
        const SizedBox(height: 28),
        _sectionHeader('WHITE CHANNEL'),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _ChannelSlider(
            label: 'White Output',
            icon: Icons.tune_rounded,
            value: _whiteChannel,
            onChanged: _onWhiteChannelChanged,
            accentColor: AppColors.neonFrost,
          ),
        ),
      ],
    );
  }

  Widget _buildAnimationsPanel() {
    final selectedAnimation = _selectedAnimationId == null
        ? null
        : tailLightAnimations.firstWhere(
            (animation) => animation.id == _selectedAnimationId,
          );

    return Column(
      key: const ValueKey('animations'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (selectedAnimation != null) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SurfaceCard(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppColors.tailRed.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      selectedAnimation.icon,
                      color: AppColors.tailRed,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Active animation',
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            color: AppColors.textSecondary,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${selectedAnimation.id}. ${selectedAnimation.name}',
                          style: GoogleFonts.spaceGrotesk(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: _isSendingCommand
                        ? null
                        : () => _selectAnimation(selectedAnimation),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.neonFrost.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: AppColors.neonFrost.withValues(alpha: 0.4),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        _isSendingCommand ? '...' : 'RESUME',
                        style: GoogleFonts.spaceGrotesk(
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          color: AppColors.neonFrost,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
        _sectionHeader('ANIMATIONS'),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _AnimationGrid(
            animations: tailLightAnimations,
            selectedAnimationId: _selectedAnimationId,
            onTap: _selectAnimation,
            isBusy: _isSendingCommand,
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
          Expanded(child: Container(height: 1, color: AppColors.outline)),
        ],
      ),
    );
  }
}

class _PowerToggle extends StatelessWidget {
  final bool isOn;
  final bool isBusy;
  final ValueChanged<bool> onChanged;

  const _PowerToggle({
    required this.isOn,
    required this.isBusy,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 88,
      height: 34,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.outline, width: 1),
      ),
      child: Stack(
        children: [
          Row(
            children: [
              _powerSegment(
                label: 'OFF',
                selected: !isOn,
                selectedColor: AppColors.overlay,
                textColor: AppColors.textSecondary,
                onTap: isBusy || !isOn ? null : () => onChanged(false),
              ),
              _powerSegment(
                label: 'ON',
                selected: isOn,
                selectedColor: AppColors.tailRed,
                textColor: Colors.white,
                onTap: isBusy || isOn ? null : () => onChanged(true),
              ),
            ],
          ),
          if (isBusy)
            const Positioned.fill(
              child: Center(
                child: SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.neonFrost,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _powerSegment({
    required String label,
    required bool selected,
    required Color selectedColor,
    required Color textColor,
    required VoidCallback? onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: selected ? selectedColor : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: GoogleFonts.spaceGrotesk(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: selected ? textColor : AppColors.textDisabled,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ),
    );
  }
}

class _RunningModeRemoteCard extends StatelessWidget {
  final TailLightRunningMode mode;
  final bool isBusy;
  final ValueChanged<TailLightRunningMode> onModeSelected;

  const _RunningModeRemoteCard({
    required this.mode,
    required this.isBusy,
    required this.onModeSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.neonFrost.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: AppColors.neonFrost.withValues(alpha: 0.28),
                        ),
                      ),
                      child: Text(
                        'STANDARD CONTROL',
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: AppColors.neonFrost,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Running Light Mode',
                      style: GoogleFonts.spaceGrotesk(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Pick the firmware layout for standard running lights.',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              if (isBusy)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.neonFrost,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            height: 44,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: AppColors.outline, width: 1),
            ),
            child: Row(
              children: [
                _modeChip(
                  label: 'ALL',
                  selected: mode == TailLightRunningMode.all,
                  onTap: isBusy
                      ? null
                      : () => onModeSelected(TailLightRunningMode.all),
                ),
                _modeChip(
                  label: 'OUTER',
                  selected: mode == TailLightRunningMode.outer,
                  onTap: isBusy
                      ? null
                      : () => onModeSelected(TailLightRunningMode.outer),
                ),
                _modeChip(
                  label: 'MIDDLE',
                  selected: mode == TailLightRunningMode.middle,
                  onTap: isBusy
                      ? null
                      : () => onModeSelected(TailLightRunningMode.middle),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _TailLightRemoteVisual(mode: mode),
          const SizedBox(height: 14),
          Text(
            'Changing the running layout sends a RUN command and hands control back to standard vehicle lighting.',
            style: GoogleFonts.inter(
              fontSize: 11,
              color: AppColors.textSecondary,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  Widget _modeChip({
    required String label,
    required bool selected,
    required VoidCallback? onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: selected ? AppColors.tailRed : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: GoogleFonts.spaceGrotesk(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : AppColors.textDisabled,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ),
    );
  }
}

class _TailLightRemoteVisual extends StatelessWidget {
  final TailLightRunningMode mode;

  const _TailLightRemoteVisual({required this.mode});

  @override
  Widget build(BuildContext context) {
    final outerActive =
        mode == TailLightRunningMode.all || mode == TailLightRunningMode.outer;
    final middleActive =
        mode == TailLightRunningMode.all || mode == TailLightRunningMode.middle;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.outline, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Tail Light Layout',
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppColors.outline, width: 1),
                ),
                child: Text(
                  switch (mode) {
                    TailLightRunningMode.all => 'RUN,ALL',
                    TailLightRunningMode.outer => 'RUN,OUTER',
                    TailLightRunningMode.middle => 'RUN,MIDDLE',
                  },
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            height: 196,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.overlay, width: 1),
            ),
            child: Stack(
              children: [
                Positioned(
                  left: 18,
                  right: 18,
                  top: 16,
                  child: Container(
                    height: 1,
                    color: Colors.white.withValues(alpha: 0.05),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 18),
                  child: Row(
                    children: [
                      Expanded(
                        child: _tailLightHousing(
                          alignRight: false,
                          outerActive: outerActive,
                          middleActive: middleActive,
                        ),
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: _tailLightHousing(
                          alignRight: true,
                          outerActive: outerActive,
                          middleActive: middleActive,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _layoutLegend(label: 'Outer rails', active: outerActive),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _layoutLegend(
                  label: 'Center rail',
                  active: middleActive,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tailLightHousing({
    required bool alignRight,
    required bool outerActive,
    required bool middleActive,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.horizontal(
          left: Radius.circular(alignRight ? 26 : 40),
          right: Radius.circular(alignRight ? 40 : 26),
        ),
        border: Border.all(color: AppColors.overlay, width: 1),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Align(
              alignment: alignRight
                  ? Alignment.centerRight
                  : Alignment.centerLeft,
              child: Container(
                width: 10,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.horizontal(
                    left: Radius.circular(alignRight ? 10 : 2),
                    right: Radius.circular(alignRight ? 2 : 10),
                  ),
                ),
              ),
            ),
          ),
          Column(
            children: [
              Expanded(
                child: _remoteStrip(
                  color: AppColors.tailRed,
                  opacity: outerActive ? 0.96 : 0.12,
                  radius: BorderRadius.circular(22),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _remoteStrip(
                  color: AppColors.tailRed,
                  opacity: middleActive ? 0.96 : 0.12,
                  radius: BorderRadius.circular(12),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _remoteStrip(
                  color: AppColors.tailRed,
                  opacity: outerActive ? 0.96 : 0.12,
                  radius: BorderRadius.circular(22),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _layoutLegend({required String label, required bool active}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: active
            ? AppColors.tailRed.withValues(alpha: 0.12)
            : AppColors.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: active
              ? AppColors.tailRed.withValues(alpha: 0.45)
              : AppColors.outline,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: active ? AppColors.tailRed : AppColors.textDisabled,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.spaceGrotesk(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: active ? AppColors.textPrimary : AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _remoteStrip({
    required Color color,
    required double opacity,
    required BorderRadius radius,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: color.withValues(alpha: opacity),
        borderRadius: radius,
        border: Border.all(
          color: Colors.white.withValues(alpha: opacity > 0.6 ? 0.08 : 0.03),
        ),
        boxShadow: opacity > 0.5
            ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.18),
                  blurRadius: 16,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
    );
  }
}

class _AnimationGrid extends StatelessWidget {
  final List<TailLightAnimation> animations;
  final int? selectedAnimationId;
  final ValueChanged<TailLightAnimation> onTap;
  final bool isBusy;

  const _AnimationGrid({
    required this.animations,
    required this.selectedAnimationId,
    required this.onTap,
    required this.isBusy,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: animations.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.34,
      ),
      itemBuilder: (context, index) {
        final animation = animations[index];
        final isSelected = selectedAnimationId == animation.id;

        return Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: isBusy ? null : () => onTap(animation),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.tailRed.withValues(alpha: 0.12)
                    : AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected
                      ? AppColors.tailRed.withValues(alpha: 0.65)
                      : AppColors.outline,
                  width: 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.tailRed.withValues(alpha: 0.18)
                              : AppColors.elevated,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          animation.icon,
                          color: isSelected
                              ? AppColors.tailRed
                              : AppColors.textSecondary,
                          size: 18,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        animation.id.toString().padLeft(2, '0'),
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 11,
                          color: isSelected
                              ? AppColors.tailRed
                              : AppColors.textDisabled,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    animation.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.spaceGrotesk(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isSelected
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isSelected ? 'LIVE' : 'PLAY ANIMATION',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: isSelected
                          ? AppColors.tailRed
                          : AppColors.textDisabled,
                      letterSpacing: 0.6,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _NamedPresetGrid extends StatelessWidget {
  final List<_NamedColorPreset> presets;
  final String? activeFirmwareName;
  final ValueChanged<_NamedColorPreset> onTap;
  final bool isBusy;

  const _NamedPresetGrid({
    required this.presets,
    required this.activeFirmwareName,
    required this.onTap,
    required this.isBusy,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: presets.map((preset) {
        final isSelected = activeFirmwareName == preset.firmwareName;
        return GestureDetector(
          onTap: isBusy ? null : () => onTap(preset),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppColors.tailRed.withValues(alpha: 0.12)
                  : AppColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isSelected
                    ? AppColors.tailRed.withValues(alpha: 0.65)
                    : AppColors.outline,
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: preset.previewColor,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: preset.previewColor.computeLuminance() > 0.75
                          ? AppColors.outline
                          : Colors.white.withValues(alpha: 0.35),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  preset.label,
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isSelected
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _ChannelSlider extends StatelessWidget {
  final String label;
  final IconData icon;
  final double value;
  final ValueChanged<double> onChanged;
  final Color accentColor;

  const _ChannelSlider({
    required this.label,
    required this.icon,
    required this.value,
    required this.onChanged,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.textSecondary, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                value == 0 ? '0' : (value * 255).round().toString(),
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
              activeTrackColor: accentColor,
              inactiveTrackColor: AppColors.outline,
              thumbColor: accentColor,
              overlayColor: accentColor.withValues(alpha: 0.12),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
            ),
            child: Slider(value: value, onChanged: onChanged),
          ),
        ],
      ),
    );
  }
}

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

  void _onSvTouch(Offset position, double width, double height) {
    final saturation = (position.dx / width).clamp(0.0, 1.0);
    final value = 1.0 - (position.dy / height).clamp(0.0, 1.0);
    widget.onColorChanged(
      HSVColor.fromAHSV(1.0, _color.hue, saturation, value),
    );
  }

  void _onHueTouch(Offset position, double width) {
    final hue = (position.dx / width * 360).clamp(0.0, 360.0);
    widget.onColorChanged(
      HSVColor.fromAHSV(1.0, hue, _color.saturation, _color.value),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentColor = _color.toColor();
    final hexValue = currentColor
        .toARGB32()
        .toRadixString(16)
        .padLeft(8, '0')
        .substring(2)
        .toUpperCase();

    return SurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
                    onPanStart: (details) =>
                        _onSvTouch(details.localPosition, width, height),
                    onPanUpdate: (details) =>
                        _onSvTouch(details.localPosition, width, height),
                    onTapDown: (details) =>
                        _onSvTouch(details.localPosition, width, height),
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
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              const height = 22.0;

              return SizedBox(
                height: height,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onPanStart: (details) =>
                      _onHueTouch(details.localPosition, width),
                  onPanUpdate: (details) =>
                      _onHueTouch(details.localPosition, width),
                  onTapDown: (details) =>
                      _onHueTouch(details.localPosition, width),
                  child: CustomPaint(
                    painter: _HueStripPainter(hue: _color.hue),
                    size: Size(width, height),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: currentColor,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppColors.outline.withValues(alpha: 0.6),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '#$hexValue',
                      style: GoogleFonts.jetBrainsMono(
                        fontSize: 14,
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'H:${_color.hue.round()}  S:${(_color.saturation * 100).round()}%  V:${(_color.value * 100).round()}%',
                      style: GoogleFonts.jetBrainsMono(
                        fontSize: 10,
                        color: AppColors.textSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const AppDivider(),
          const SizedBox(height: 14),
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
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: widget.recentColors.map((color) {
                    final isSelected =
                        color.toARGB32() == currentColor.toARGB32();

                    return GestureDetector(
                      onTap: () => widget.onRecentColorTap(color),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected
                                ? Colors.white
                                : AppColors.outline.withValues(alpha: 0.6),
                            width: isSelected ? 2 : 1,
                          ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: color.withValues(alpha: 0.5),
                                    blurRadius: 6,
                                    spreadRadius: 1,
                                  ),
                                ]
                              : null,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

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

    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          colors: [Colors.white, baseColor],
        ).createShader(rect),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, Colors.black],
        ).createShader(rect),
    );

    final center = Offset(saturation * size.width, (1 - value) * size.height);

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
  bool shouldRepaint(_SvSquarePainter oldDelegate) {
    return oldDelegate.hue != hue ||
        oldDelegate.saturation != saturation ||
        oldDelegate.value != value;
  }
}

class _HueStripPainter extends CustomPainter {
  final double hue;

  const _HueStripPainter({required this.hue});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(4));
    final colors = List.generate(
      13,
      (index) => HSVColor.fromAHSV(1, index * 30.0, 1, 1).toColor(),
    );

    canvas.drawRRect(
      rrect,
      Paint()..shader = LinearGradient(colors: colors).createShader(rect),
    );

    final center = Offset((hue / 360) * size.width, size.height / 2);
    final radius = size.height / 2 + 2;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_HueStripPainter oldDelegate) {
    return oldDelegate.hue != hue;
  }
}
