// ignore_for_file: prefer_initializing_formals

import 'package:equatable/equatable.dart';

import 'reading_position.dart';

class KhatamPlan extends Equatable {
  final String id;
  final String userId;
  final String name;
  final ReadingPosition startPosition;
  final String startSource;
  final DateTime? _startDate;
  final DateTime? _targetDate;
  final String status;
  final DateTime? completedDate;

  final int? _targetDays;
  final int? _currentDay;
  final int? _totalPages;
  final int? _readPages;

  const KhatamPlan({
    required this.id,
    this.userId = '',
    String? name,
    String? title,
    this.startPosition = const ReadingPosition(page: 1),
    this.startSource = 'manual',
    DateTime? startDate,
    DateTime? targetDate,
    this.status = 'active',
    this.completedDate,
    int? targetDays,
    int? currentDay,
    int? totalPages,
    int? readPages,
  }) : name = name ?? title ?? 'Target Khatam',
       _startDate = startDate,
       _targetDate = targetDate,
       _targetDays = targetDays,
       _currentDay = currentDay,
       _totalPages = totalPages,
       _readPages = readPages;

  KhatamPlan copyWith({
    String? id,
    String? userId,
    String? name,
    ReadingPosition? startPosition,
    String? startSource,
    DateTime? startDate,
    DateTime? targetDate,
    String? status,
    DateTime? completedDate,
    int? targetDays,
    int? currentDay,
    int? totalPages,
    int? readPages,
  }) {
    return KhatamPlan(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      startPosition: startPosition ?? this.startPosition,
      startSource: startSource ?? this.startSource,
      startDate: startDate ?? _startDate,
      targetDate: targetDate ?? _targetDate,
      status: status ?? this.status,
      completedDate: completedDate ?? this.completedDate,
      targetDays: targetDays ?? _targetDays,
      currentDay: currentDay ?? _currentDay,
      totalPages: totalPages ?? _totalPages,
      readPages: readPages ?? _readPages,
    );
  }

  DateTime get startDate => _startDate ?? DateTime(2026, 1, 1);
  DateTime get targetDate =>
      _targetDate ??
      (_targetDays != null
          ? startDate.add(Duration(days: _targetDays))
          : startDate.add(const Duration(days: 30)));

  String get title => name;
  int get targetDays =>
      _targetDays ?? targetDate.difference(startDate).inDays + 1;
  int get currentDay => _currentDay ?? 1;
  int get totalPages => _totalPages ?? 604;
  int get readPages => _readPages ?? 0;
  bool get isActive => status == 'active';
  bool get isCompleted => status == 'completed';

  @override
  List<Object?> get props => [
    id,
    userId,
    name,
    startPosition,
    startSource,
    startDate,
    targetDate,
    status,
    completedDate,
    _targetDays,
    _currentDay,
    _totalPages,
    _readPages,
  ];
}
