import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../main.dart';
import '../widgets/shared_widgets.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _autoConnect = true;
  String _defaultMode = 'standard';
  String _deviceName = 'Tail-L Pro';
  int _effectSpeed = 60;

  void _editDeviceName() {
    final controller = TextEditingController(text: _deviceName);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.elevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Device Name',
          style: GoogleFonts.spaceGrotesk(
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        content: TextField(
          controller: controller,
          style: GoogleFonts.spaceGrotesk(color: AppColors.textPrimary),
          cursorColor: AppColors.tailRed,
          decoration: InputDecoration(
            hintText: 'Enter device name',
            hintStyle: GoogleFonts.inter(color: AppColors.textDisabled),
            enabledBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: AppColors.outline),
            ),
            focusedBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: AppColors.tailRed),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Cancel',
                style: GoogleFonts.inter(color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () {
              setState(() => _deviceName = controller.text.trim());
              Navigator.of(ctx).pop();
            },
            child: Text('Save',
                style: GoogleFonts.inter(color: AppColors.tailRed)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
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
                    'Settings',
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

            const SizedBox(height: 28),

            // ── Content ──────────────────────────────────────────────────────
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  // DEVICE
                  const SectionLabel('DEVICE'),
                  const SizedBox(height: 10),
                  SurfaceCard(
                    child: Column(
                      children: [
                        _tappableRow(
                          label: 'Device Name',
                          value: _deviceName,
                          onTap: _editDeviceName,
                          showChevron: true,
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          child: AppDivider(),
                        ),
                        _infoRow(
                          label: 'MAC Address',
                          value: 'AA:BB:CC:DD:EE:FF',
                          mono: true,
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          child: AppDivider(),
                        ),
                        _infoRow(
                          label: 'Firmware',
                          value: 'v2.1.4',
                          mono: true,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  // CONNECTION
                  const SectionLabel('CONNECTION'),
                  const SizedBox(height: 10),
                  SurfaceCard(
                    child: Column(
                      children: [
                        _toggleRow(
                          label: 'Auto-Connect',
                          subtitle: 'Reconnect to last device on launch',
                          value: _autoConnect,
                          onChanged: (v) => setState(() => _autoConnect = v),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  // DEFAULTS
                  const SectionLabel('DEFAULTS'),
                  const SizedBox(height: 10),
                  SurfaceCard(
                    child: Column(
                      children: [
                        _segmentedRow(
                          label: 'Mode on Connect',
                          options: const [
                            ('standard', 'Standard'),
                            ('rgb', 'RGB'),
                          ],
                          selected: _defaultMode,
                          onChanged: (v) => setState(() => _defaultMode = v),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          child: AppDivider(),
                        ),
                        _sliderRow(
                          label: 'Effect Speed',
                          value: _effectSpeed,
                          min: 10,
                          max: 120,
                          unit: 'BPM',
                          onChanged: (v) => setState(() => _effectSpeed = v),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  // ABOUT
                  const SectionLabel('ABOUT'),
                  const SizedBox(height: 10),
                  SurfaceCard(
                    child: Column(
                      children: [
                        _infoRow(label: 'App Version', value: '1.0.0'),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          child: AppDivider(),
                        ),
                        _infoRow(label: 'Build', value: '2026.03'),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          child: AppDivider(),
                        ),
                        _infoRow(label: 'Made by', value: 'MachaDev'),
                      ],
                    ),
                  ),

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Row helpers ──────────────────────────────────────────────────────────────

  Widget _tappableRow({
    required String label,
    required String value,
    required VoidCallback onTap,
    bool showChevron = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                value,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
              if (showChevron) ...[
                const SizedBox(width: 6),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textDisabled,
                  size: 18,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow({
    required String label,
    required String value,
    bool mono = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 14,
              color: AppColors.textPrimary,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: mono
                ? GoogleFonts.jetBrainsMono(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  )
                : GoogleFonts.inter(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
          ),
        ],
      ),
    );
  }

  Widget _toggleRow({
    required String label,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: AppColors.tailRed,
            activeTrackColor: AppColors.tailRed.withValues(alpha: 0.3),
            inactiveThumbColor: AppColors.textDisabled,
            inactiveTrackColor: AppColors.outline,
          ),
        ],
      ),
    );
  }

  Widget _segmentedRow({
    required String label,
    required List<(String, String)> options,
    required String selected,
    required ValueChanged<String> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 14,
              color: AppColors.textPrimary,
            ),
          ),
          const Spacer(),
          Container(
            height: 32,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: AppColors.elevated,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.outline),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: options.map((opt) {
                final (id, optLabel) = opt;
                final isSelected = selected == id;
                return GestureDetector(
                  onTap: () => onChanged(id),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.tailRed : Colors.transparent,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      optLabel,
                      style: GoogleFonts.spaceGrotesk(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isSelected
                            ? Colors.white
                            : AppColors.textSecondary,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sliderRow({
    required String label,
    required int value,
    required int min,
    required int max,
    required String unit,
    required ValueChanged<int> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                '$value $unit',
                style: GoogleFonts.jetBrainsMono(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderThemeData(
              trackHeight: 4,
              activeTrackColor: AppColors.tailRed,
              inactiveTrackColor: AppColors.outline,
              thumbColor: AppColors.tailRed,
              overlayColor: AppColors.tailRed.withValues(alpha: 0.1),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
            ),
            child: Slider(
              value: value.toDouble(),
              min: min.toDouble(),
              max: max.toDouble(),
              divisions: max - min,
              onChanged: (v) => onChanged(v.round()),
            ),
          ),
        ],
      ),
    );
  }
}
