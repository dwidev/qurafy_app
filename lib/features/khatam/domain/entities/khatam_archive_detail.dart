import 'package:equatable/equatable.dart';

import 'khatam_archive.dart';
import 'khatam_archive_day.dart';

class KhatamArchiveDetail extends Equatable {
  const KhatamArchiveDetail({required this.archive, required this.readingDays});

  final KhatamArchive archive;
  final List<KhatamArchiveDay> readingDays;

  @override
  List<Object?> get props => [archive, readingDays];
}
