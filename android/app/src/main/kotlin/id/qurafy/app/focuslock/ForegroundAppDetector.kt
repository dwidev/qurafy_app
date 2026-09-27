package id.qurafy.app.focuslock

import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context

/**
 * Pembaca aplikasi yang sedang ada di depan layar.
 *
 * Dipisah sebagai interface supaya `FocusGuardService` tidak terikat pada satu
 * cara pembacaan: Jalur A di `docs/focus-mode-android-roadmap.md` memakai
 * `UsageStatsManager`, dan kalau nanti pindah ke AccessiblityService (Jalur B)
 * hanya implementasinya yang diganti.
 */
interface ForegroundAppDetector {
  /**
   * Package aplikasi terdepan saat ini, atau `null` kalau tidak ada yang bisa
   * dilaporkan — termasuk saat yang terdepan justru Qurafy sendiri.
   */
  fun currentForegroundPackage(): String?
}

/**
 * Pembacaan lewat `UsageStatsManager.queryEvents()` (Jalur A).
 *
 * Membutuhkan izin `PACKAGE_USAGE_STATS`. Tanpa izin itu `queryEvents`
 * mengembalikan kosong, dan detektor melaporkan `null` — gagal ke arah tidak
 * memblokir, sesuai sifat Android yang fail-open.
 *
 * Pemanggilnya harus dari main thread: satu-satunya state di sini adalah
 * kursor waktu, dan kursor itu hanya maju di dalam `currentForegroundPackage`.
 */
class UsageStatsForegroundAppDetector(private val context: Context) : ForegroundAppDetector {
  private val usageStats: UsageStatsManager? =
    context.getSystemService(Context.USAGE_STATS_SERVICE) as? UsageStatsManager

  /** Batas awal jendela query berikutnya. */
  private var windowStart: Long = 0L

  private var lastKnown: String? = null

  override fun currentForegroundPackage(): String? {
    val manager = usageStats ?: return null
    val now = System.currentTimeMillis()

    // Query pertama setelah service hidup tidak perlu menelusuri berjam-jam ke
    // belakang: satu menit cukup untuk tahu aplikasi apa yang sedang di depan.
    if (windowStart == 0L) windowStart = now - FIRST_WINDOW_MS

    val events = try {
      manager.queryEvents(windowStart, now)
    } catch (error: Exception) {
      // Beberapa perangkat melempar SecurityException saat izin dicabut di
      // tengah jalan. Perlakukan sama seperti izin tidak ada.
      return null
    }

    val event = UsageEvents.Event()
    while (events.hasNextEvent()) {
      events.getNextEvent(event)
      if (event.eventType == EVENT_ACTIVITY_RESUMED) lastKnown = event.packageName
    }
    windowStart = now

    // Qurafy sendiri tidak pernah dikunci (roadmap §3A): aplikasi ini harus
    // tetap bisa dibuka dari overlay, dan overlay yang menutupi Qurafy akan
    // membuat tombol "Kembali ke Qurafy" menutup dirinya sendiri.
    return lastKnown?.takeIf { it != context.packageName }
  }

  private companion object {
    /**
     * `ACTIVITY_RESUMED` (API 29+) dan `MOVE_TO_FOREGROUND` yang deprecated
     * punya nilai yang sama, yaitu 1. Dipakai sebagai angka langsung supaya
     * satu jalur kode berlaku untuk API 24 ke atas tanpa cabang versi.
     */
    const val EVENT_ACTIVITY_RESUMED = 1

    const val FIRST_WINDOW_MS = 60_000L
  }
}
