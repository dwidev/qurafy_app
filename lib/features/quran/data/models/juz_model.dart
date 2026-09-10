import '../../domain/entities/juz.dart';

class JuzModel extends Juz {
  const JuzModel({
    required super.id,
    required super.juzNumber,
    required super.versesCount,
  });

  factory JuzModel.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as int? ?? json['juz_number'] as int? ?? 1;
    final juzNumber =
        json['juz_number'] as int? ?? json['juzNumber'] as int? ?? id;
    final versesCount =
        json['verses_count'] as int? ?? json['versesCount'] as int? ?? 0;

    return JuzModel(id: id, juzNumber: juzNumber, versesCount: versesCount);
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'juzNumber': juzNumber, 'versesCount': versesCount};
  }
}
