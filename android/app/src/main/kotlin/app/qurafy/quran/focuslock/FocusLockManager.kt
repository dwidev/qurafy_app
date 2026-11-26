package app.qurafy.quran.focuslock

import android.content.Context
import android.content.SharedPreferences
import android.os.Build
import android.provider.Settings

/**
 * Sumber kebenaran sisi Android untuk izin dan state kunci aplikasi.
 *
 * Android tidak punya dialog izin untuk fitur ini: `SYSTEM_ALERT_WINDOW` hanya
 * bisa dinyalakan user di Pengaturan sistem. Karena itu manager ini membaca
 * izin, bukan memintanya.
 *
 * Izinnya satu, bukan dua (D-AD-6): mode kunci menyeluruh hanya butuh overlay.
 * Usage Access sudah dibuang bersama daftar aplikasi per-pilihan
 * (`docs/focus-mode-android-roadmap.md` §0).
 *
 * Pemetaan status ke `FocusLockAuthStatus`: izin overlay ada = `approved`,
 * pernah diberikan lalu dicabut = `denied`, belum pernah diberikan sama sekali
 * = `notDetermined`, dan API di bawah 26 = `unsupported`.
 */
object FocusLockManager {
  const val APPROVED = "approved"
  const val DENIED = "denied"
  const val NOT_DETERMINED = "notDetermined"
  const val UNSUPPORTED = "unsupported"

  /** API 26 versi terendah yang punya `TYPE_APPLICATION_OVERLAY`. */
  private const val MIN_SUPPORTED_SDK = Build.VERSION_CODES.O

  /** Sebutan izin di pesan penolakan, sama dengan label di Pengaturan Android. */
  const val OVERLAY_LABEL = "Tampil di atas aplikasi lain"

  internal const val PREFS_NAME = "focus_lock_native"
  private const val KEY_OVERLAY_SEEN = "overlay_seen"

  /**
   * Dinyalakan `FocusGuardService` selama penjaga hidup. Disimpan di memori,
   * bukan di prefs, karena setelah proses mati penjaganya memang ikut mati:
   * flag tersimpan akan berbohong tepat di kasus yang paling perlu jujur.
   */
  @Volatile
  private var guardRunning = false

  /**
   * Dinyalakan `MainActivity` selama Activity hidup. Dipakai penjaga sebagai
   * jaring pengaman kalau Activity dibunuh sistem tanpa melewati
   * `onActivityStopped` (D-AD-5).
   */
  @Volatile
  private var hostAlive = false

  fun authStatus(context: Context): String {
    if (Build.VERSION.SDK_INT < MIN_SUPPORTED_SDK) return UNSUPPORTED

    if (hasOverlay(context)) {
      rememberGranted(context)
      return APPROVED
    }

    // "Pernah diberikan lalu dicabut" hanya bisa dibedakan dari "belum pernah
    // diberikan" kalau pemberian sebelumnya diingat: `canDrawOverlays`
    // mengembalikan nilai yang sama untuk kedua keadaan itu.
    if (hasSeen(context, KEY_OVERLAY_SEEN)) return DENIED

    return NOT_DETERMINED
  }

  fun hasOverlay(context: Context): Boolean = Settings.canDrawOverlays(context)

  /**
   * Nama izin yang belum aktif, memakai sebutan yang sama dengan layar
   * Pengaturan Android. Dipakai pesan penolakan supaya user langsung tahu layar
   * mana yang harus dibuka, bukan hanya tahu bahwa "izin belum lengkap".
   */
  fun missingPermissions(context: Context): List<String> =
    if (hasOverlay(context)) emptyList() else listOf(OVERLAY_LABEL)

  /**
   * Gerbang izin untuk memasang kunci. Tidak ada yang disimpan: mode kunci
   * menyeluruh tidak punya daftar aplikasi, jadi satu-satunya syaratnya adalah
   * izin overlay (D-AD-1).
   */
  fun canApplyShield(context: Context): Boolean = authStatus(context) == APPROVED

  fun status(context: Context): Map<String, Any> {
    val running = guardRunning
    return mapOf(
      "isShieldActive" to running,
      // Di Android artinya bukan lagi "ada daftar aplikasi tersimpan",
      // melainkan "penjaga benar-benar sedang berjalan" (roadmap §7).
      "isSelectionValid" to running,
      "authStatus" to authStatus(context),
      // DND dipisah dari `authStatus`, bukan nilai baru di enum yang sama
      // (D-AD-7): DND tidak pernah memblokir sesi, jadi "approved" tidak boleh
      // berarti dua hal berbeda. `dndGranted` = izinnya dipegang user,
      // `dndActive` = rule-nya benar-benar sedang menyala.
      "dndGranted" to FocusDndController.isPolicyAccessGranted(context),
      "dndActive" to FocusDndController.isActive(context),
    )
  }

  /** Dipanggil `FocusGuardService` saat hidup dan saat mati. */
  fun setGuardRunning(running: Boolean) {
    guardRunning = running
  }

  /**
   * Dipakai `MainActivity` sebagai penanda sesi saat rekonsiliasi DND: penjaga
   * hidup selama sesi baca berlangsung, dan flag ini hilang bersama prosesnya —
   * jadi setelah cold start ia menjawab "tidak ada sesi hidup" (roadmap §3D).
   */
  fun isGuardRunning(): Boolean = guardRunning

  /** Dipanggil `MainActivity` dari `onCreate` dan `onDestroy`. */
  fun setHostAlive(alive: Boolean) {
    hostAlive = alive
  }

  fun isHostAlive(): Boolean = hostAlive

  private fun hasSeen(context: Context, key: String): Boolean =
    prefs(context).getBoolean(key, false)

  private fun rememberGranted(context: Context) {
    prefs(context).edit().putBoolean(KEY_OVERLAY_SEEN, true).apply()
  }

  /**
   * Penyimpanan bersama fitur ini. Dipakai juga oleh `FocusDndController` untuk
   * ID rule Jangan Ganggu: dua keadaan itu hidup di rentang waktu yang sama, dan
   * memisahkan berkasnya hanya menambah satu kunci yang bisa tidak sinkron.
   */
  internal fun prefs(context: Context): SharedPreferences =
    context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
}
