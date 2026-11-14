import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/share_card/domain/constants/share_card_pro_catalog.dart';
import 'package:qurafy_app/features/share_card/domain/enums/share_card_backdrop.dart';
import 'package:qurafy_app/features/share_card/domain/enums/share_card_font.dart';
import 'package:qurafy_app/features/share_card/domain/enums/share_card_gradient_option.dart';
import 'package:qurafy_app/features/share_card/domain/enums/share_card_session_style.dart';
import 'package:qurafy_app/features/share_card/domain/enums/share_card_style.dart';

/// User Free harus tetap punya pilihan di setiap dimensi; kalau tidak, kartu
/// gratis kehilangan kelayakan dibagikan.
void main() {
  test('user free selalu menyisakan pilihan gratis di tiap dimensi', () {
    expect(
      ShareCardStyle.values.any(
        (s) => !ShareCardProCatalog.locksStyle(s, isPro: false),
      ),
      isTrue,
    );
    expect(
      ShareCardSessionStyle.values.any(
        (s) => !ShareCardProCatalog.locksSessionStyle(s, isPro: false),
      ),
      isTrue,
    );
    expect(
      ShareCardGradient.values.any(
        (g) => !ShareCardProCatalog.locksGradient(g, isPro: false),
      ),
      isTrue,
    );
    expect(
      ShareCardBackdrop.values.any(
        (b) => !ShareCardProCatalog.locksBackdrop(b, isPro: false),
      ),
      isTrue,
    );
    expect(
      ShareCardFont.values.any(
        (f) => !ShareCardProCatalog.locksFont(f, isPro: false),
      ),
      isTrue,
    );
  });

  test('user pro tidak terkunci di dimensi mana pun', () {
    expect(
      ShareCardStyle.values.every(
        (s) => !ShareCardProCatalog.locksStyle(s, isPro: true),
      ),
      isTrue,
    );
    expect(
      ShareCardSessionStyle.values.every(
        (s) => !ShareCardProCatalog.locksSessionStyle(s, isPro: true),
      ),
      isTrue,
    );
  });

  test('Pro hanya membatasi pilihan susunan kartu', () {
    expect(ShareCardProCatalog.proStyles, isNotEmpty);
    expect(ShareCardProCatalog.proSessionStyles, isNotEmpty);
  });

  test('gradasi, latar foto, dan font terbuka untuk semua tier', () {
    expect(ShareCardProCatalog.proGradients, isEmpty);
    expect(ShareCardProCatalog.proBackdrops, isEmpty);
    expect(ShareCardProCatalog.proFonts, isEmpty);
    expect(
      ShareCardGradient.values.every(
        (g) => !ShareCardProCatalog.locksGradient(g, isPro: false),
      ),
      isTrue,
    );
    expect(
      ShareCardBackdrop.values.every(
        (b) => !ShareCardProCatalog.locksBackdrop(b, isPro: false),
      ),
      isTrue,
    );
    expect(
      ShareCardFont.values.every(
        (f) => !ShareCardProCatalog.locksFont(f, isPro: false),
      ),
      isTrue,
    );
  });

  test('gaya gratis tampil lebih dulu, lalu gaya Pro', () {
    final styles = ShareCardProCatalog.orderedStyles;
    final firstProIndex = styles.indexWhere(
      (style) => ShareCardProCatalog.proStyles.contains(style),
    );

    expect(styles.toSet(), ShareCardStyle.values.toSet());
    expect(styles.length, ShareCardStyle.values.length);
    expect(
      styles
          .skip(firstProIndex)
          .every((style) => ShareCardProCatalog.proStyles.contains(style)),
      isTrue,
    );

    final sessionStyles = ShareCardProCatalog.orderedSessionStyles;
    final firstProSessionIndex = sessionStyles.indexWhere(
      (style) => ShareCardProCatalog.proSessionStyles.contains(style),
    );

    expect(sessionStyles.toSet(), ShareCardSessionStyle.values.toSet());
    expect(
      sessionStyles
          .skip(firstProSessionIndex)
          .every(
            (style) => ShareCardProCatalog.proSessionStyles.contains(style),
          ),
      isTrue,
    );
  });
}
