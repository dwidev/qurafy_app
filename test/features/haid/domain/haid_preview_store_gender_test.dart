import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/haid/domain/haid_preview_store.dart';

void main() {
  final store = HaidPreviewStore.instance;

  setUp(store.resetForTest);
  tearDown(store.resetForTest);

  group('HaidPreviewStore gender gating', () {
    test('default mati sampai fitur diaktifkan', () {
      expect(store.haidEnabled, isFalse);
      expect(store.isActive, isFalse);

      store.startToday();
      expect(store.isActive, isFalse);
      expect(store.isPromptDue, isFalse);
    });

    test('aktif hanya setelah haidEnabled true', () {
      store.setHaidEnabled(true);
      store.startToday();

      expect(store.isActive, isTrue);
      expect(store.shouldShowQuranNotice, isTrue);
    });
  });

  group('HaidPreviewStore Quran notice', () {
    test('tampil sekali per siklus dan bisa dimatikan', () {
      store.setHaidEnabled(true);
      store.startToday();

      expect(store.shouldShowQuranNotice, isTrue);
      store.markQuranNoticeShown();
      expect(store.shouldShowQuranNotice, isFalse);

      store.setQuranNoticeEnabled(false);
      expect(store.shouldShowQuranNotice, isFalse);
    });

    test('tidak tampil saat tracker mati', () {
      store.setHaidEnabled(true);
      store.startToday();
      store.setHaidEnabled(false);

      expect(store.shouldShowQuranNotice, isFalse);
    });
  });
}
