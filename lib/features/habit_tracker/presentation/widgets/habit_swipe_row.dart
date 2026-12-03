import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';

/// Baris habit yang bisa digeser ke kiri untuk menampilkan aksi **Edit**,
/// **Pin**, dan **Hapus**.
///
/// Geseran dibatasi 144px (tiga tombol kompak). Lepas jari: menempel ke
/// terbuka bila melewati 56px, selain itu menutup. Tidak ada aksi yang berjalan
/// hanya karena digeser; pengguna harus menekan tombolnya. Ketuk baris tetap
/// berarti centang/lepas centang, bukan membuka form edit.
class HabitSwipeRow extends StatefulWidget {
  final Widget child;
  final bool isPinned;
  final VoidCallback onEdit;
  final VoidCallback onPin;
  final VoidCallback onDelete;

  const HabitSwipeRow({
    super.key,
    required this.child,
    required this.isPinned,
    required this.onEdit,
    required this.onPin,
    required this.onDelete,
  });

  @override
  State<HabitSwipeRow> createState() => _HabitSwipeRowState();
}

class _HabitSwipeRowState extends State<HabitSwipeRow> {
  static const double _actionWidth = 48.0;
  static const double _maxOffset = _actionWidth * 3;
  static const double _openThreshold = 56.0;

  double _offset = 0.0;
  bool _dragging = false;

  @override
  void didUpdateWidget(covariant HabitSwipeRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Baris yang berubah status pin (dan mungkin berpindah posisi) selalu
    // kembali tertutup supaya bisa digeser lagi dari awal.
    if (oldWidget.isPinned != widget.isPinned && _offset != 0.0) {
      _offset = 0.0;
    }
  }

  void _onDragUpdate(DragUpdateDetails details) {
    setState(() {
      _dragging = true;
      _offset = (_offset + details.delta.dx).clamp(-_maxOffset, 0.0);
    });
  }

  void _onDragEnd(DragEndDetails details) {
    setState(() {
      _dragging = false;
      _offset = _offset.abs() > _openThreshold ? -_maxOffset : 0.0;
    });
  }

  void _close() => setState(() => _offset = 0.0);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return ClipRect(
      child: Stack(
        children: [
          Positioned.fill(
            child: Align(
              alignment: Alignment.centerRight,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _SwipeAction(
                    icon: LucideIcons.pencil,
                    label: context.l10n.habitEdit,
                    onTap: () {
                      _close();
                      widget.onEdit();
                    },
                  ),
                  _SwipeAction(
                    icon: LucideIcons.pin,
                    label: widget.isPinned
                        ? context.l10n.habitUnpin
                        : context.l10n.habitPin,
                    onTap: () {
                      _close();
                      widget.onPin();
                    },
                  ),
                  _SwipeAction(
                    icon: LucideIcons.trash2,
                    label: context.l10n.habitDeleteAction,
                    onTap: () {
                      _close();
                      widget.onDelete();
                    },
                  ),
                ],
              ),
            ),
          ),
          GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragUpdate: _onDragUpdate,
            onHorizontalDragEnd: _onDragEnd,
            child: AnimatedContainer(
              duration: _dragging
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              width: double.infinity,
              transform: Matrix4.translationValues(_offset, 0, 0),
              color: colors.surface,
              child: widget.child,
            ),
          ),
        ],
      ),
    );
  }
}

class _SwipeAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _SwipeAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return SizedBox(
      width: _HabitSwipeRowState._actionWidth,
      child: Material(
        color: colors.surface,
        child: InkWell(
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16.0, color: colors.ink),
              const SizedBox(height: 2.0),
              Text(
                label,
                style: typo.caption.copyWith(
                  fontSize: 10.0,
                  fontWeight: FontWeight.w500,
                  color: colors.body,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
