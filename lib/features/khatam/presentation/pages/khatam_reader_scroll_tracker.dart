import 'package:flutter/material.dart';

import '../../../quran/domain/entities/verse.dart';
import '../../../quran/domain/entities/position.dart';

/// Mutable options / flags consumed by [VerseScrollTracker] on every scroll
/// evaluation. Kept as plain read/write fields (no callback contract) so the
/// owning State can just flip flags without wiring extra getters.
class VerseScrollOptions {
  VerseScrollOptions({
    required this.verseKeys,
    this.isStarted = false,
    this.isAutoScrolling = false,
  });

  /// Map of `verseKey` -> the [GlobalKey] attached to that verse's widget.
  final Map<String, GlobalKey> verseKeys;

  /// Whether the reading session has started. Tracking is a no-op until true.
  bool isStarted;

  /// Whether a programmatic (auto) scroll is currently in-flight.
  /// Tracking is skipped while true to avoid fighting the animation.
  bool isAutoScrolling;
}

/// Result of a successful [VerseScrollTracker.evaluate] call.
typedef VerseScrollResult = ({Position position, double progress});

/// Determines which verse is currently "active" (i.e. sitting just below the
/// header) as the user scrolls, and computes the reading progress fraction.
///
/// Scrolling back up never regresses the active verse or progress — once the
/// user has reached a given verse index, scrolling upward to re-read earlier
/// verses will not update [Position] or progress again until they
/// scroll past that same index going forward.
class VerseScrollTracker {
  VerseScrollTracker({required this.options});

  final VerseScrollOptions options;

  int? _lastVisibleIndex;

  /// Resets tracking state. Call this whenever the verse list changes
  /// identity (new schedule/surah loaded) or after an auto-scroll completes
  /// and you want tracking to re-baseline from the new position.
  void reset() {
    _lastVisibleIndex = null;
  }

  /// Evaluates the current scroll position and returns the new
  /// [Position] + progress fraction if an update should be applied,
  /// or `null` if nothing should change (including the "scrolled up" case).
  ///
  /// [isAtBottom] menandai daftar sudah mentok di dasar layar. Dalam kondisi
  /// itu seluruh porsi sudah lewat, jadi ayat terakhir porsi yang berlaku —
  /// bukan ayat yang kebetulan masih menyentuh garis baca di atas layar.
  VerseScrollResult? evaluate({
    required BuildContext context,
    required List<Verse> verses,
    required Position currentPosition,
    required double progressFraction,
    required double headerHeight,
    bool isAtBottom = false,
  }) {
    if (!options.isStarted || verses.isEmpty || options.isAutoScrolling) {
      return null;
    }

    int? visibleIndex;
    if (isAtBottom) {
      visibleIndex = verses.length - 1;
    } else {
      for (int i = verses.length - 1; i >= 0; i--) {
        final verse = verses[i];
        final key = options.verseKeys[verse.verseKey];
        final renderBox = key?.currentContext?.findRenderObject() as RenderBox?;
        if (renderBox != null && renderBox.hasSize) {
          final position = renderBox.localToGlobal(Offset.zero);
          if (position.dy <= headerHeight + 20) {
            visibleIndex = i;
            break;
          }
        }
      }
    }

    if (visibleIndex == null) return null;

    // Disable updates when the user scrolls back up (index regresses).
    if (_lastVisibleIndex != null && visibleIndex < _lastVisibleIndex!) {
      return null;
    }
    _lastVisibleIndex = visibleIndex;

    final activeVerse = verses[visibleIndex];
    final activeSurah = activeVerse.surahNumber;
    final calculatedProgress = ((visibleIndex + 1) / verses.length).clamp(
      0.0,
      1.0,
    );

    final isDifferentVerse =
        activeVerse.verseNumber != currentPosition.verse ||
        activeSurah != currentPosition.surah;
    final shouldUpdateProgress = calculatedProgress > progressFraction;

    if (!isDifferentVerse && !shouldUpdateProgress) return null;

    return (
      position: activeVerse.toReadingPosition(),
      progress: shouldUpdateProgress ? calculatedProgress : progressFraction,
    );
  }
}
