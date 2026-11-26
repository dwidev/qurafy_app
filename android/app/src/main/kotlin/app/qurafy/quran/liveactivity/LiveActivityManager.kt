package app.qurafy.quran.liveactivity

import android.content.Context

/**
 * Padanan `LiveActivityManager` sisi iOS (`ios/Runner/LiveActivityManager.swift`).
 *
 * Menyimpan satu sesi yang sedang berjalan dan menerjemahkan perintah
 * start/pause/resume/end menjadi state + notifikasi Live Activity. Sesi aktif
 * disimpan di memori, sama seperti `Activity<ReadingTimerAttributes>?` di iOS:
 * begitu proses mati, tidak ada sesi — dan itu memang benar, karena timer-nya
 * sendiri juga ikut berhenti bersama proses.
 *
 * Ini singleton karena sesi baca hanya ada satu di satu waktu; `PhysicalTimerShell`
 * juga tidak mungkin membuka dua sesi sekaligus.
 */
object LiveActivityManager {
  private var attributes: ReadingTimerAttributes? = null
  private var state: ReadingTimerState? = null

  /**
   * Memulai sesi baru. Sesi lama ditutup lebih dulu supaya tidak ada dua kartu
   * berdiri berdampingan — persis `endTimer()` di awal `startTimer` iOS.
   *
   * `startTimeMillis` adalah epoch awal sesi. Pada update berikutnya yang
   * bergerak adalah `activeStartTimeMillis`, bukan ini: nilai ini tetap sebagai
   * acuan durasi total.
   */
  fun start(
    context: Context,
    scheduleId: String,
    planTitle: String,
    dayInfo: String,
    startSurahName: String,
    startVerse: Int,
    endSurahName: String,
    endVerse: Int,
    startTimeMillis: Long,
  ) {
    end(context)

    attributes = ReadingTimerAttributes(
      scheduleId = scheduleId,
      planTitle = planTitle,
      dayInfo = dayInfo,
      startSurahName = startSurahName,
      startVerse = startVerse,
      endSurahName = endSurahName,
      endVerse = endVerse,
      startTimeMillis = startTimeMillis,
    )

    // Sesi baru selalu mulai dalam keadaan berjalan, sama dengan iOS yang
    // membangun ContentState(isPlaying = true) di dalam startTimer.
    state = ReadingTimerState(
      isPlaying = true,
      pausedElapsedSeconds = 0,
      activeStartTimeMillis = startTimeMillis,
      targetTitle = targetTitle(
        startSurahName = startSurahName,
        startVerse = startVerse,
        endSurahName = endSurahName,
        endVerse = endVerse,
      ),
    )

    publish(context)
  }

  /**
   * Memperbarui sesi yang sedang berjalan.
   *
   * Diabaikan kalau tidak ada sesi aktif: `PhysicalTimerShell` memanggil pause
   * dan resume lewat jalur yang sama dengan iOS, dan di sana pun `guard let
   * activity` membuat panggilan tanpa sesi tidak melakukan apa-apa.
   *
   * `newStartTimeMillis` diisi saat resume. Kalau kosong sementara state
   * berjalan, acuannya dihitung mundur dari kini memakai durasi yang sudah
   * terkumpul — perilaku yang sama dengan `Date().addingTimeInterval(...)` di
   * `LiveActivityManager.updateTimer` iOS.
   */
  fun update(
    context: Context,
    isPlaying: Boolean,
    pausedElapsedSeconds: Int,
    newStartTimeMillis: Long?,
    targetTitle: String,
  ) {
    if (attributes == null) return

    val activeStartTimeMillis = if (isPlaying) {
      newStartTimeMillis
        ?.takeIf { it > 0 }
        ?: (System.currentTimeMillis() - pausedElapsedSeconds * 1000L)
    } else {
      null
    }

    state = ReadingTimerState(
      isPlaying = isPlaying,
      pausedElapsedSeconds = pausedElapsedSeconds,
      activeStartTimeMillis = activeStartTimeMillis,
      // Judul target adalah bagian dari ContentState, bukan atribut sesi.
      // Kalau pemanggil tidak mengirimnya, nilai yang sedang tampil dipertahankan
      // supaya kartu tidak kehilangan barisnya saat pause/resume.
      targetTitle = targetTitle.ifBlank { state?.targetTitle ?: "" },
    )

    publish(context)
  }

  /**
   * Menutup sesi: notifikasi dicabut dan service dilepas.
   *
   * Service dimatikan lewat perintah eksplisit, bukan lewat `stopSelf` di dalam
   * service, karena hanya jalur ini yang tahu sesi benar-benar selesai —
   * sama pembagiannya dengan `endTimer` iOS.
   */
  fun end(context: Context) {
    val hadSession = attributes != null

    attributes = null
    state = null

    if (hadSession) {
      LiveActivityService.stop(context)
    }
  }

  private fun publish(context: Context) {
    val currentAttributes = attributes ?: return
    val currentState = state ?: return

    // Service yang benar-benar membangun dan memasang notifikasinya: hanya
    // foreground service yang bisa mempertahankan kartu di lock screen, dan
    // hanya dia yang tahu kapan dirinya sudah boleh berhenti.
    LiveActivityService.start(context, currentAttributes, currentState)
  }

  private fun targetTitle(
    startSurahName: String,
    startVerse: Int,
    endSurahName: String,
    endVerse: Int,
  ): String = "$startSurahName $startVerse → $endSurahName $endVerse"
}
