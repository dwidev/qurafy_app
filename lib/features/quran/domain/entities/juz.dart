import 'package:equatable/equatable.dart';

class Juz extends Equatable {
  final int id;
  final int juzNumber;
  final int versesCount;

  const Juz({
    required this.id,
    required this.juzNumber,
    required this.versesCount,
  });

  @override
  List<Object?> get props => [id, juzNumber, versesCount];
}
