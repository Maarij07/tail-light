import 'package:flutter/material.dart';

class TailLightAnimation {
  final int id;
  final String name;
  final IconData icon;

  const TailLightAnimation({
    required this.id,
    required this.name,
    required this.icon,
  });
}

const List<TailLightAnimation> tailLightAnimations = [
  TailLightAnimation(id: 1, name: 'Circular Flow', icon: Icons.sync_rounded),
  TailLightAnimation(id: 2, name: 'Row Sweep', icon: Icons.east_rounded),
  TailLightAnimation(
    id: 3,
    name: 'Tetris Stack',
    icon: Icons.view_column_rounded,
  ),
  TailLightAnimation(
    id: 4,
    name: 'Center-Out Alert',
    icon: Icons.keyboard_double_arrow_left_rounded,
  ),
  TailLightAnimation(
    id: 5,
    name: 'Stack Fill',
    icon: Icons.vertical_align_top_rounded,
  ),
  TailLightAnimation(
    id: 6,
    name: 'Raindrop Fall',
    icon: Icons.water_drop_rounded,
  ),
  TailLightAnimation(
    id: 7,
    name: 'Night Rider Scanner',
    icon: Icons.compare_arrows_rounded,
  ),
  TailLightAnimation(id: 8, name: 'Pulse Wave', icon: Icons.graphic_eq_rounded),
  TailLightAnimation(
    id: 9,
    name: 'Aurora Ribbons',
    icon: Icons.auto_awesome_rounded,
  ),
  TailLightAnimation(
    id: 10,
    name: 'Return-Flow Stack',
    icon: Icons.undo_rounded,
  ),
  TailLightAnimation(
    id: 11,
    name: 'Top Flash Cascade',
    icon: Icons.flash_on_rounded,
  ),
  TailLightAnimation(
    id: 12,
    name: 'Sequential Intensity Wash',
    icon: Icons.waterfall_chart_rounded,
  ),
  TailLightAnimation(
    id: 13,
    name: 'Single-Row Return Stack',
    icon: Icons.subdirectory_arrow_left_rounded,
  ),
  TailLightAnimation(
    id: 14,
    name: 'Three-Zone Flicker',
    icon: Icons.blur_on_rounded,
  ),
  TailLightAnimation(
    id: 15,
    name: 'Staged Smooth Flicker',
    icon: Icons.tune_rounded,
  ),
  TailLightAnimation(
    id: 16,
    name: 'Mirror Bridge Return',
    icon: Icons.swap_horiz_rounded,
  ),
  TailLightAnimation(
    id: 17,
    name: 'Randomized Show Mix',
    icon: Icons.shuffle_rounded,
  ),
  TailLightAnimation(
    id: 18,
    name: 'Right-Wipe Terminal Blink',
    icon: Icons.last_page_rounded,
  ),
  TailLightAnimation(
    id: 19,
    name: 'Center Fold Out-In',
    icon: Icons.unfold_more_rounded,
  ),
  TailLightAnimation(
    id: 20,
    name: 'Wave Heartbeat',
    icon: Icons.favorite_border_rounded,
  ),
];
