import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';

class FocusModeSheet extends StatefulWidget {
  final int? dayNumber;
  final String? targetTitle;
  final String? estimatedReading;
  final bool isResume;
  final void Function(bool isPhysical, bool isFocusMode) onStart;

  const FocusModeSheet({
    super.key,
    this.dayNumber,
    this.targetTitle,
    this.estimatedReading,
    this.isResume = false,
    required this.onStart,
  });

  @override
  State<FocusModeSheet> createState() => _FocusModeSheetState();
}

class _FocusModeSheetState extends State<FocusModeSheet> {
  bool _isPhysical = false;
  bool _isFocusMode = true;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space4,
        QurafySpacing.space2,
        QurafySpacing.space4,
        QurafySpacing.space6,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 32,
              height: 4,
              decoration: BoxDecoration(
                color: colors.edgeSoft,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: QurafySpacing.space3),

          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.isResume ? 'Lanjutkan Membaca' : 'Mulai Membaca',
                style: typography.heading.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.ink,
                  fontSize: 20.0,
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: colors.edgeSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(LucideIcons.x, color: colors.ink, size: 16),
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space4),

          // Target Card Info
          Container(
            padding: const EdgeInsets.all(QurafySpacing.space4),
            decoration: BoxDecoration(
              color: colors.edgeSoft,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colors.accentSoft,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'HARI KE-${widget.dayNumber ?? 1}',
                              style: typography.caption.copyWith(
                                color: colors.accent,
                                fontSize: 9.0,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            widget.isResume
                                ? 'LANJUTKAN TARGET'
                                : 'TARGET HARI INI',
                            style: typography.caption.copyWith(
                              color: colors.muted,
                              fontSize: 10.0,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        widget.targetTitle ?? 'Al-Baqarah 1 → 10',
                        style: typography.body.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colors.ink,
                          fontSize: 16.0,
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  children: [
                    Icon(LucideIcons.clock, color: colors.muted, size: 14),
                    const SizedBox(width: 4),
                    Text(
                      widget.estimatedReading != null
                          ? '~${widget.estimatedReading}'
                          : '~10 mnt',
                      style: typography.caption.copyWith(
                        color: colors.muted,
                        fontSize: 12.0,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: QurafySpacing.space4),

          // UX: Media Selection Title
          Text(
            'METODE MEMBACA',
            style: typography.caption.copyWith(
              color: colors.faint,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
              fontSize: 10.0,
            ),
          ),
          const SizedBox(height: QurafySpacing.space2),

          // Media Selection Buttons Side-by-Side
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _isPhysical = false;
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: !_isPhysical ? colors.accentSoft : colors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: !_isPhysical ? colors.accent : colors.edge,
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          LucideIcons.smartphone,
                          color: !_isPhysical ? colors.accent : colors.muted,
                          size: 20,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Baca di App',
                          style: typography.body.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colors.ink,
                            fontSize: 13.0,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: QurafySpacing.space3),
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _isPhysical = true;
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: _isPhysical ? colors.accentSoft : colors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _isPhysical ? colors.accent : colors.edge,
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          LucideIcons.bookOpen,
                          color: _isPhysical ? colors.accent : colors.muted,
                          size: 20,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Al-Quran Fisik',
                          style: typography.body.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colors.ink,
                            fontSize: 13.0,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space4),

          // Focus Mode Toggle Switch Tile
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: QurafySpacing.space4,
              vertical: QurafySpacing.space3,
            ),
            decoration: BoxDecoration(
              border: Border.all(color: colors.edgeSoft, width: 1.0),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Icon(
                  _isFocusMode ? LucideIcons.lock : LucideIcons.unlock,
                  color: _isFocusMode ? colors.accent : colors.muted,
                  size: 20,
                ),
                const SizedBox(width: QurafySpacing.space3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Focus Mode',
                        style: typography.body.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colors.ink,
                          fontSize: 14.0,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Batasi distraksi & kunci aplikasi lain.',
                        style: typography.caption.copyWith(
                          color: colors.muted,
                          fontSize: 11.0,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch.adaptive(
                  value: _isFocusMode,
                  activeThumbColor: colors.accent,
                  activeTrackColor: colors.accentSoft,
                  onChanged: (val) {
                    setState(() {
                      _isFocusMode = val;
                    });
                  },
                ),
              ],
            ),
          ),

          // Dynamic warning message if Focus Mode is toggled ON
          AnimatedSize(
            duration: const Duration(milliseconds: 150),
            child: Container(
              height: _isFocusMode ? null : 0,
              padding: _isFocusMode
                  ? const EdgeInsets.only(
                      top: QurafySpacing.space3,
                      left: QurafySpacing.space1,
                      right: QurafySpacing.space1,
                    )
                  : EdgeInsets.zero,
              child: _isFocusMode
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          LucideIcons.alertCircle,
                          color: colors.muted,
                          size: 14,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _isPhysical
                                ? 'Aplikasi Qurafy akan terkunci dalam mode timer fokus hingga target membaca selesai.'
                                : 'Perangkat akan memblokir pembukaan aplikasi lain (simulasi Guided Access / App Pinning) selama sesi ini berlangsung.',
                            style: typography.caption.copyWith(
                              color: colors.muted,
                              fontSize: 11.0,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    )
                  : const SizedBox.shrink(),
            ),
          ),
          const SizedBox(height: QurafySpacing.space6),

          // Primary Confirm Button
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                widget.onStart(_isPhysical, _isFocusMode);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.ink,
                foregroundColor: colors.paper,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: Text(
                widget.isResume ? 'Lanjutkan Membaca' : 'Mulai Membaca',
                style: typography.body.copyWith(
                  color: colors.paper,
                  fontWeight: FontWeight.bold,
                  fontSize: 15.0,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
