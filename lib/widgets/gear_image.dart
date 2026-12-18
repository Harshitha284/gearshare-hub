import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/gear_item.dart';

/// Shared resilient image renderer with styled category placeholder fallback
/// so offline states or broken URLs never display red error boxes.
class GearImage extends StatelessWidget {
  final String imageSource;
  final GearCategory category;
  final String? fallbackLabel;
  final BoxFit fit;
  final bool darkSurface;

  const GearImage({
    super.key,
    required this.imageSource,
    required this.category,
    this.fallbackLabel,
    this.fit = BoxFit.cover,
    this.darkSurface = false,
  });

  IconData get _categoryIcon {
    switch (category) {
      case GearCategory.camera:
        return Icons.photo_camera_outlined;
      case GearCategory.camping:
        return Icons.terrain_outlined;
      case GearCategory.boardgames:
        return Icons.casino_outlined;
      case GearCategory.audio:
        return Icons.graphic_eq_rounded;
      case GearCategory.bharatanatyam:
        return Icons.auto_awesome_outlined;
      case GearCategory.dance:
        return Icons.music_note_outlined;
      case GearCategory.electronics:
        return Icons.devices_outlined;
      case GearCategory.furniture:
        return Icons.chair_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isRemote = imageSource.startsWith('http');
    if (isRemote || kIsWeb) {
      return Image.network(
        imageSource,
        fit: fit,
        errorBuilder: (_, __, ___) => _Placeholder(
          icon: _categoryIcon,
          emoji: category.emoji,
          label: fallbackLabel ?? category.label,
          darkSurface: darkSurface,
        ),
      );
    }

    return Image.file(
      File(imageSource),
      fit: fit,
      errorBuilder: (_, __, ___) => _Placeholder(
        icon: _categoryIcon,
        emoji: category.emoji,
        label: fallbackLabel ?? category.label,
        darkSurface: darkSurface,
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  final IconData icon;
  final String emoji;
  final String label;
  final bool darkSurface;

  const _Placeholder({
    required this.icon,
    required this.emoji,
    required this.label,
    required this.darkSurface,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: darkSurface ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: darkSurface
                  ? Colors.white.withValues(alpha: 0.1)
                  : Colors.white,
              shape: BoxShape.circle,
              border: Border.all(
                color: darkSurface
                    ? Colors.white.withValues(alpha: 0.18)
                    : const Color(0xFFE2E8F0),
              ),
            ),
            child: Icon(
              icon,
              size: 24,
              color: darkSurface
                  ? const Color(0xFFCBD5E1)
                  : const Color(0xFF475569),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$emoji $label',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: darkSurface
                  ? const Color(0xFFE2E8F0)
                  : const Color(0xFF475569),
            ),
          ),
        ],
      ),
    );
  }
}
