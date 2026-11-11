import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../extensions/context_extension.dart';

/// Pemilih jam dua roda (jam & menit) yang terbuka langsung di dalam kartu
/// form — tanpa dialog atau bottom sheet.
///
/// Setiap perpindahan item memberi haptic ringan. Item juga bisa diketuk untuk
/// melompat ke nilainya. Begitu roda menit berhenti (digeser atau diketuk),
/// [onMinuteSelected] dipanggil supaya pemilih bisa langsung ditutup.
class QfInlineTimePicker extends StatefulWidget {
  final int hour;
  final int minute;
  final void Function(int hour, int minute) onChanged;
  final VoidCallback? onMinuteSelected;

  /// Jam pertama yang tampil di roda. Default 0 (tengah malam).
  final int hourStart;

  /// Jumlah pilihan jam. Default 24.
  final int hourCount;

  /// Menit pertama yang tampil. Dipakai saat jam aktif punya batas bawah.
  final int minuteStart;

  /// Jumlah pilihan menit. Default 60.
  final int minuteCount;

  /// Nilai jam di bawah ini tetap tampil tetapi tidak bisa dipilih (abu-abu).
  final int disabledHourBefore;

  /// Nilai menit di bawah ini nonaktif. Hanya berlaku saat jam terpilih sama
  /// dengan [disabledHourBefore].
  final int disabledMinuteBefore;

  const QfInlineTimePicker({
    super.key,
    required this.hour,
    required this.minute,
    required this.onChanged,
    this.onMinuteSelected,
    this.hourStart = 0,
    this.hourCount = 24,
    this.minuteStart = 0,
    this.minuteCount = 60,
    this.disabledHourBefore = 0,
    this.disabledMinuteBefore = 0,
  });

  @override
  State<QfInlineTimePicker> createState() => _InlineTimePickerState();
}

class _InlineTimePickerState extends State<QfInlineTimePicker> {
  static const double _itemExtent = 32.0;
  static const Duration _snap = Duration(milliseconds: 180);

  late final FixedExtentScrollController _hourController =
      FixedExtentScrollController(
        initialItem: (widget.hour - widget.hourStart).clamp(
          0,
          widget.hourCount - 1,
        ),
      );

  late FixedExtentScrollController _minuteController = _buildMinuteController();

  late int _hour = widget.hour.clamp(
    widget.hourStart,
    widget.hourStart + widget.hourCount - 1,
  );
  late int _minute = widget.minute.clamp(
    widget.minuteStart,
    widget.minuteStart + widget.minuteCount - 1,
  );

  FixedExtentScrollController _buildMinuteController() {
    return FixedExtentScrollController(
      initialItem: (widget.minute - widget.minuteStart).clamp(
        0,
        widget.minuteCount - 1,
      ),
    );
  }

  @override
  void didUpdateWidget(covariant QfInlineTimePicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.minuteStart != widget.minuteStart ||
        oldWidget.minuteCount != widget.minuteCount) {
      _minuteController.dispose();
      _minuteController = _buildMinuteController();
      _minute = widget.minute.clamp(
        widget.minuteStart,
        widget.minuteStart + widget.minuteCount - 1,
      );
    }
  }

  @override
  void dispose() {
    _hourController.dispose();
    _minuteController.dispose();
    super.dispose();
  }

  void _selectHour(int value) {
    final safe = value < widget.disabledHourBefore
        ? widget.disabledHourBefore
        : value;
    if (safe != value) {
      _hourController.animateToItem(
        safe - widget.hourStart,
        duration: _snap,
        curve: Curves.easeOutCubic,
      );
      return;
    }
    _hour = safe;
    if (_hour == widget.disabledHourBefore &&
        _minute < widget.disabledMinuteBefore) {
      _minute = widget.disabledMinuteBefore;
    }
    widget.onChanged(_hour, _minute);
  }

  void _selectMinute(int value) {
    final safe =
        _hour == widget.disabledHourBefore &&
            value < widget.disabledMinuteBefore
        ? widget.disabledMinuteBefore
        : value;
    if (safe != value) {
      _minuteController.animateToItem(
        safe - widget.minuteStart,
        duration: _snap,
        curve: Curves.easeOutCubic,
      );
      return;
    }
    _minute = safe;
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
            start: widget.hourStart,
            count: widget.hourCount,
            disabledBefore: widget.disabledHourBefore,
            itemExtent: _itemExtent,
            snapDuration: _snap,
            onSelected: _selectHour,
            onTapItem: (value) {
              HapticFeedback.selectionClick();
              final safe = value < widget.disabledHourBefore
                  ? widget.disabledHourBefore
                  : value;
              _selectHour(value);
              _hourController.animateToItem(
                safe - widget.hourStart,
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
              start: widget.minuteStart,
              count: widget.minuteCount,
              disabledBefore: _hour == widget.disabledHourBefore
                  ? widget.disabledMinuteBefore
                  : 0,
              itemExtent: _itemExtent,
              snapDuration: _snap,
              onSelected: _selectMinute,
              onTapItem: (value) {
                HapticFeedback.selectionClick();
                final min = _hour == widget.disabledHourBefore
                    ? widget.disabledMinuteBefore
                    : 0;
                final safe = value < min ? min : value;
                _selectMinute(value);
                _minuteController.animateToItem(
                  safe - widget.minuteStart,
                  duration: _snap,
                  curve: Curves.easeOutCubic,
                );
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
  final int start;
  final int count;
  final int disabledBefore;
  final double itemExtent;
  final Duration snapDuration;
  final ValueChanged<int> onSelected;
  final ValueChanged<int> onTapItem;

  const _Wheel({
    required this.controller,
    this.start = 0,
    required this.count,
    this.disabledBefore = 0,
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
              onSelected(index + start);
            },
            childDelegate: ListWheelChildBuilderDelegate(
              childCount: count,
              builder: (context, index) {
                final value = index + start;
                final disabled = value < disabledBefore;
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onTapItem(value),
                  child: Center(
                    child: Text(
                      '$value'.padLeft(2, '0'),
                      style: TextStyle(
                        fontSize: 15.0,
                        fontWeight: FontWeight.w500,
                        color: disabled ? colors.faint : colors.ink,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
