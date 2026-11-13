/// Model kartu bagikan: entitas domain, enum, dan konstanta.
///
/// Barrel dipertahankan supaya pemakai di luar feature cukup mengimpor satu
/// jalur. Semua definisi murni tinggal di `domain/`; data contoh adalah urusan
/// presentasi.
library;

export '../domain/constants/share_card_constants.dart';
export '../domain/entities/share_card_data.dart';
export '../domain/entities/share_card_session_reference.dart';
export '../domain/entities/share_card_stat.dart';
export '../domain/enums/share_card_backdrop.dart';
export '../domain/enums/share_card_corners.dart';
export '../domain/enums/share_card_font.dart';
export '../domain/enums/share_card_gradient_option.dart';
export '../domain/enums/share_card_ratio.dart';
export '../domain/enums/share_card_session_style.dart';
export '../domain/enums/share_card_style.dart';
export '../domain/enums/share_card_subject.dart';
export '../domain/utils/share_card_date_label.dart';
export 'models/share_card_demo.dart';
