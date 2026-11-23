import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/khatam/presentation/pages/khatam_reader_scroll_tracker.dart';
import 'package:qurafy_app/features/quran/domain/entities/verse.dart';

const _anNasVerses = 6;

Verse _verse(int number) => Verse(
  id: number,
  verseNumber: number,
  verseKey: '114:$number',
  textUthmani: 'ayat $number',
  pageNumber: 604,
  juzNumber: 30,
);

void main() {
  testWidgets('daftar di dasar menyimpan ayat terakhir porsi', (tester) async {
    final verseKeys = <String, GlobalKey>{};
    final verses = [for (var i = 1; i <= _anNasVerses; i++) _verse(i)];

    await tester.pumpWidget(
      MaterialApp(
        home: ListView(
          children: [
            for (final verse in verses)
              SizedBox(
                key: verseKeys[verse.verseKey] = GlobalKey(),
                height: 200,
                child: Text(verse.textUthmani),
              ),
          ],
        ),
      ),
    );

    final tracker = VerseScrollTracker(
      options: VerseScrollOptions(verseKeys: verseKeys, isStarted: true),
    );

    final result = tracker.evaluate(
      context: tester.element(find.byType(ListView)),
      verses: verses,
      currentPosition: verses.first.toReadingPosition(),
      progressFraction: 0.0,
      headerHeight: 100.0,
      isAtBottom: true,
    );

    expect(result?.position.verse, _anNasVerses);
    expect(result?.progress, 1.0);
  });

  testWidgets('garis baca tetap dipakai selama belum di dasar', (tester) async {
    final verseKeys = <String, GlobalKey>{};
    final verses = [for (var i = 1; i <= _anNasVerses; i++) _verse(i)];

    await tester.pumpWidget(
      MaterialApp(
        home: ListView(
          children: [
            for (final verse in verses)
              SizedBox(
                key: verseKeys[verse.verseKey] = GlobalKey(),
                height: 200,
                child: Text(verse.textUthmani),
              ),
          ],
        ),
      ),
    );

    final tracker = VerseScrollTracker(
      options: VerseScrollOptions(verseKeys: verseKeys, isStarted: true),
    );

    final result = tracker.evaluate(
      context: tester.element(find.byType(ListView)),
      verses: verses,
      currentPosition: verses.first.toReadingPosition(),
      progressFraction: 0.0,
      headerHeight: 100.0,
    );

    expect(result?.position.verse, 1);
  });
}
