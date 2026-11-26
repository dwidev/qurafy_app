package app.qurafy.quran.liveactivity

/**
 * Salinan Android dari `ReadingTimerAttributes` sisi iOS
 * (`ios/QurafyWidgets/ReadingTimerAttributes.swift`).
 *
 * Dipisah dari manager supaya bentuk datanya terbaca sebagai kontrak, bukan
 * sebagai variabel yang berserakan di dalam builder notifikasi. Nama fieldnya
 * sengaja sama dengan versi Swift supaya dua platform bisa dibandingkan baris
 * per baris saat salah satu berubah.
 */
data class ReadingTimerAttributes(
  val scheduleId: String,
  val planTitle: String,
  val dayInfo: String,
  val startSurahName: String,
  val startVerse: Int,
  val endSurahName: String,
  val endVerse: Int,
  /** Epoch millis saat sesi pertama kali dimulai. */
  val startTimeMillis: Long,
) {
  /**
   * Padanan `isSingleSurah` di iOS: satu surah kalau nama awal dan akhir sama.
   * Pencocokan tidak peka huruf besar-kecil dan spasi pinggir, sama seperti
   * versi Swift.
   */
  val isSingleSurah: Boolean
    get() =
      startSurahName.trim().lowercase() == endSurahName.trim().lowercase()

  /**
   * Teks target yang ditampilkan di isi notifikasi. Untuk satu surah, memakai
   * bentuk "Al-Baqarah • Ayat 1 → 20" supaya rentang ayat terbaca sebagai satu
   * kalimat; untuk lintas surah, "Al-Baqarah 1 → An-Nas 5" (sama dengan
   * cabang tampilan di `LockScreenLiveActivityView`).
   */
  fun targetText(): String =
    if (isSingleSurah) {
      "$startSurahName • Ayat $startVerse → $endVerse"
    } else {
      "$startSurahName $startVerse → $endSurahName $endVerse"
    }

  companion object {
    const val DEFAULT_PLAN_TITLE = "Target Khatam"
    const val DEFAULT_DAY_INFO = "Hari (1/30)"
    const val DEFAULT_START_SURAH = "Al-Baqarah"
    const val DEFAULT_END_SURAH = "Al-Baqarah"
    const val DEFAULT_START_VERSE = 1
    const val DEFAULT_END_VERSE = 20
  }
}

/**
 * Salinan Android dari `ReadingTimerAttributes.ContentState` sisi iOS.
 *
 * `activeStartTimeMillis` hanya terisi saat sesi berjalan; saat dijeda nilainya
 * null dan yang dipakai adalah [pausedElapsedSeconds] yang dibekukan.
 */
data class ReadingTimerState(
  val isPlaying: Boolean,
  val pausedElapsedSeconds: Int,
  val activeStartTimeMillis: Long?,
  val targetTitle: String,
)
