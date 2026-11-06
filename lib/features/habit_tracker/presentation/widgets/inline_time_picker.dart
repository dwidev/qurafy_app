import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/extensions/context_extension.dart';

/// Pemilih jam dua roda (jam & menit) yang terbuka langsung di dalam kartu
/// form — tanpa dialog atau bottom sheet.
///
/// Setiap perpindahan item memberi haptic ringan. Item juga bisa diketuk untuk
/// melompat ke nilainya. Begitu roda menit berhenti (digeser atau diketuk),
/// [onMinuteSelected] dipanggil supaya pemilih bisa langsung ditutup.
class InlineTimePicker extends StatefulWidget {
  final int hour;
  final int minute;
  final void Function(int hour, int minute) onChanged;
  final VoidCallback? onMinuteSelected;

  const InlineTimePicker({
    super.key,
    required this.hour,
    required this.minute,
    required this.onChanged,
    this.onMinuteSelected,
  });

  @override
  State<InlineTimePicker> createState() => _InlineTimePickerState();
}

class _InlineTimePickerState extends State<InlineTimePicker> {
  static const double _itemExtent = 32.0;
  static const Duration _snap = Duration(milliseconds: 180);

  late final FixedExtentScrollController _hourController =
      FixedExtentScrollController(initialItem: widget.hour);
  late final FixedExtentScrollController _minuteController =
      FixedExtentScrollController(initialItem: widget.minute);

  late int _hour = widget.hour;
  late int _minute = widget.minute;

  @override
  void dispose() {
    _hourController.dispose();
    _minuteController.dispose();
    super.dispose();
  }

  void _selectHour(int value) {
    _hour = value;
    widget.onChanged(_hour, _minute);
  }

  void _selectMinute(int value) {
    _minute = value;
    widget.onChanged(_hour, _minute);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return SizedBox(
      height: _itemExtent * 4,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _Wheel(
            controller: _hourController,
            count: 24,
            itemExtent: _itemExtent,
            snapDuration: _snap,
            onSelected: _selectHour,
            onTapItem: (value) {
              _selectHour(value);
              _hourController.animateToItem(
                value,
                duration: _snap,
                curve: Curves.easeOutCubic,
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: Text(
              ':',
              style: TextStyle(
                fontSize: 18.0,
                fontWeight: FontWeight.w500,
                color: colors.faint,
              ),
            ),
          ),
          NotificationListener<ScrollEndNotification>(
            onNotification: (_) {
              widget.onMinuteSelected?.call();
              return false;
            },
            child: _Wheel(
              controller: _minuteController,
              count: 60,
              itemExtent: _itemExtent,
              snapDuration: _snap,
              onSelected: _selectMinute,
              onTapItem: (value) {
                HapticFeedback.selectionClick();
                _selectMinute(value);
                widget.onMinuteSelected?.call();
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Wheel extends StatelessWidget {
  final FixedExtentScrollController controller;
  final int count;
  final double itemExtent;
  final Duration snapDuration;
  final ValueChanged<int> onSelected;
  final ValueChanged<int> onTapItem;

  const _Wheel({
    required this.controller,
    required this.count,
    required this.itemExtent,
    required this.snapDuration,
    required this.onSelected,
    required this.onTapItem,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return SizedBox(
      width: 64.0,
      child: Stack(
        alignment: Alignment.center,
        children: [
          IgnorePointer(
            child: Container(
              height: itemExtent,
              decoration: BoxDecoration(
                color: colors.edgeSoft.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(10.0),
              ),
            ),
          ),
          ListWheelScrollView.useDelegate(
            controller: controller,
            itemExtent: itemExtent,
            physics: const FixedExtentScrollPhysics(),
            diameterRatio: 1.7,
            perspective: 0.002,
            onSelectedItemChanged: (index) {
              HapticFeedback.selectionClick();
              onSelected(index);
            },
            childDelegate: ListWheelChildBuilderDelegate(
              childCount: count,
              builder: (context, index) => GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onTapItem(index),
                child: Center(
                  child: Text(
                    '$index'.padLeft(2, '0'),
                    style: TextStyle(
                      fontSize: 15.0,
                      fontWeight: FontWeight.w500,
                      color: colors.ink,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
