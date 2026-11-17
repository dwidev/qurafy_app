import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../domain/entities/habit.dart';
import 'habit_check_tile.dart';
import 'habit_swipe_row.dart';

/// Daftar amalan dengan animasi ala drag-and-drop saat urutannya berubah.
///
/// Saat sebuah habit dipin, barisnya "terangkat" dari daftar lalu melayang ke
/// posisi barunya; daftar di bawahnya langsung menata ulang. Lepas pin
/// mengulang hal yang sama ke arah bawah.
class AnimatedHabitList extends StatefulWidget {
  final List<Habit> habits;
  final DateTime date;
  final void Function(Habit) onToggle;
  final void Function(Habit) onIncrement;
  final void Function(Habit) onDecrement;
  final void Function(Habit) onPin;
  final void Function(Habit) onDelete;
  final void Function(Habit)? onEdit;

  const AnimatedHabitList({
    super.key,
    required this.habits,
    required this.date,
    required this.onToggle,
    required this.onIncrement,
    required this.onDecrement,
    required this.onPin,
    required this.onDelete,
    this.onEdit,
  });

  @override
  State<AnimatedHabitList> createState() => _AnimatedHabitListState();
}

class _AnimatedHabitListState extends State<AnimatedHabitList>
    with SingleTickerProviderStateMixin {
  static const _duration = Duration(milliseconds: 240);
  static const _flightDuration = Duration(milliseconds: 380);

  final _stackKey = GlobalKey();
  final _rowKeys = <String, GlobalKey>{};
  late GlobalKey<AnimatedListState> _listKey = GlobalKey();
  late final List<Habit> _items = List.of(widget.habits);

  late final AnimationController _flight = AnimationController(
    vsync: this,
    duration: _flightDuration,
  );
  Rect? _flightFrom;
  Rect? _flightTo;
  Habit? _flightHabit;
  String? _hiddenId;
  int _generation = 0;

  bool _syncing = false;
  List<Habit>? _queued;

  @override
  void initState() {
    super.initState();
    _flight.addStatusListener((status) {
      if (status == AnimationStatus.completed) _finishFlight();
    });
  }

  @override
  void dispose() {
    _flight.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant AnimatedHabitList oldWidget) {
    super.didUpdateWidget(oldWidget);
    _queued = widget.habits;
    if (!_syncing) _run();
  }

  Future<void> _run() async {
    _syncing = true;
    while (_queued != null && mounted) {
      final next = _queued!;
      _queued = null;
      await _apply(next);
    }
    _syncing = false;
  }

  Future<void> _apply(List<Habit> next) async {
    if (_flight.isAnimating) {
      _flight.value = 1.0;
      await _wait(Duration.zero);
      if (!mounted) return;
    }

    // Urutan berubah tanpa tambah/hapus: animasikan baris yang pindah.
    final sameIds =
        _items.length == next.length &&
        _items.every((h) => next.any((n) => n.id == h.id));
    if (sameIds && !_sameOrder(_items, next)) {
      await _animateReorder(next);
      if (!mounted) return;
    }

    for (var i = _items.length - 1; i >= 0; i--) {
      if (next.any((h) => h.id == _items[i].id)) continue;
      final removed = _items.removeAt(i);
      _rowKeys.remove(removed.id);
      _listKey.currentState?.removeItem(
        i,
        (context, animation) => _buildAnimated(removed, animation),
        duration: _duration,
      );
      await _wait(_duration);
      if (!mounted) return;
    }

    for (var i = 0; i < next.length; i++) {
      if (i < _items.length && _items[i].id == next[i].id) {
        _items[i] = next[i];
        continue;
      }

      final existing = _items.indexWhere((h) => h.id == next[i].id);
      if (existing != -1) {
        _animateReorder(next);
        return;
      }

      _items.insert(i, next[i]);
      _listKey.currentState?.insertItem(i, duration: _duration);
      await _wait(_duration);
      if (!mounted) return;
    }

    if (mounted) setState(() {});
  }

  Future<void> _animateReorder(List<Habit> next) async {
    final movedId = _movedId(_items, next);
    _flightHabit = _items.firstWhere((h) => h.id == movedId);
    _flightFrom = _rectOf(movedId);

    setState(() {
      _items
        ..clear()
        ..addAll(next);
      _hiddenId = movedId;
      _generation++;
      _listKey = GlobalKey();
    });

    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;

    _flightTo = _rectOf(movedId);
    if (_flightFrom == null || _flightTo == null) {
      _finishFlight();
      return;
    }

    _flight.forward(from: 0.0);
  }

  void _finishFlight() {
    if (!mounted) return;
    setState(() {
      _hiddenId = null;
      _flightHabit = null;
      _flightFrom = null;
      _flightTo = null;
    });
  }

  Future<void> _wait(Duration duration) => Future<void>.delayed(duration);

  bool _sameOrder(List<Habit> a, List<Habit> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id) return false;
    }
    return true;
  }

  /// Item yang benar-benar berpindah. Prioritas: habit yang status pin-nya
  /// berubah; fallback: perpindahan indeks terjauh.
  String _movedId(List<Habit> before, List<Habit> after) {
    for (final habit in after) {
      final matches = before.where((h) => h.id == habit.id);
      if (matches.isEmpty) continue;
      if (matches.first.isPinned != habit.isPinned) return habit.id;
    }

    var moved = after.isEmpty ? '' : after.first.id;
    var maxDelta = 0;
    for (var i = 0; i < after.length; i++) {
      final oldIndex = before.indexWhere((h) => h.id == after[i].id);
      final delta = (oldIndex - i).abs();
      if (oldIndex != -1 && delta > maxDelta) {
        maxDelta = delta;
        moved = after[i].id;
      }
    }
    return moved;
  }

  Rect? _rectOf(String id) {
    final rowContext = _rowKeys[id]?.currentContext;
    final stackContext = _stackKey.currentContext;
    if (rowContext == null || stackContext == null) return null;

    final box = rowContext.findRenderObject() as RenderBox?;
    final stackBox = stackContext.findRenderObject() as RenderBox?;
    if (box == null || stackBox == null || !box.hasSize) return null;

    final topLeft = stackBox.globalToLocal(box.localToGlobal(Offset.zero));
    return topLeft & box.size;
  }

  Widget _buildAnimated(Habit habit, Animation<double> animation) {
    return SizeTransition(
      sizeFactor: animation,
      alignment: Alignment.topCenter,
      child: FadeTransition(
        opacity: animation,
        child: _rowContent(habit, showDivider: false),
      ),
    );
  }

  Widget _rowContent(Habit habit, {required bool showDivider}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showDivider)
          Divider(
            height: 1.0,
            thickness: 1.0,
            indent: 48.0,
            endIndent: 16.0,
            color: context.colors.edgeSoft,
          ),
        HabitSwipeRow(
          // Generasi baru setelah reorder memaksa state swipe dibuat ulang,
          // supaya baris yang baru dipindah tidak mewarisi gesture/offset lama.
          key: ValueKey('swipe-${habit.id}-$_generation'),
          isPinned: habit.isPinned,
          onEdit: () => widget.onEdit?.call(habit),
          onPin: () => widget.onPin(habit),
          onDelete: () => widget.onDelete(habit),
          child: HabitCheckTile(
            habit: habit,
            date: widget.date,
            onToggle: widget.onToggle,
            onIncrement: widget.onIncrement,
            onDecrement: widget.onDecrement,
          ),
        ),
      ],
    );
  }

  Widget _buildRow(Habit habit, int index) {
    final isHidden = _hiddenId == habit.id;
    final content = _rowContent(habit, showDivider: index > 0);

    return KeyedSubtree(
      key: _rowKeys.putIfAbsent(habit.id, GlobalKey.new),
      child: IgnorePointer(
        ignoring: isHidden,
        child: isHidden
            ? AnimatedBuilder(
                animation: _flight,
                builder: (context, child) {
                  final reveal = ((_flight.value - 0.86) / 0.14).clamp(
                    0.0,
                    1.0,
                  );
                  return Opacity(opacity: reveal, child: child);
                },
                child: content,
              )
            : content,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      key: _stackKey,
      children: [
        AnimatedList(
          key: _listKey,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          initialItemCount: _items.length,
          itemBuilder: (context, index, animation) {
            if (index >= _items.length) return const SizedBox.shrink();
            return SizeTransition(
              sizeFactor: animation,
              alignment: Alignment.topCenter,
              child: _buildRow(_items[index], index),
            );
          },
        ),
        if (_flightHabit != null && _flightFrom != null && _flightTo != null)
          AnimatedBuilder(
            animation: _flight,
            builder: (context, _) {
              final raw = _flight.value.clamp(0.0, 1.0);
              final t = Curves.easeOutCubic.transform(raw);
              final rect = Rect.lerp(_flightFrom, _flightTo, t)!;
              final ghostOpacity = ((1.0 - raw) / 0.14).clamp(0.0, 1.0);
              final scale =
                  1.0 + 0.015 * (raw < 0.5 ? raw / 0.5 : (1 - raw) / 0.5);

              return Positioned.fromRect(
                rect: rect,
                child: IgnorePointer(
                  child: Opacity(
                    opacity: ghostOpacity,
                    child: Transform.scale(
                      scale: scale,
                      child: Container(
                        decoration: BoxDecoration(
                          color: context.colors.surface,
                          borderRadius: BorderRadius.circular(18.0),
                          boxShadow: qfCardShadow(context),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: _rowContent(_flightHabit!, showDivider: false),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}
