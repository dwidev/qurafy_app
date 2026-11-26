package app.qurafy.quran.focuslock

import android.app.AutomaticZenRule
import android.app.NotificationManager
import android.content.ComponentName
import android.content.Context
import android.net.Uri
import android.os.Build
import android.service.notification.ZenPolicy
import android.util.Log

/**
 * Jangan Ganggu (DND) selama sesi baca.
 *
 * Jalur ini terpisah dari overlay: ia tidak menutupi apa pun, hanya menyenyapkan
 * notifikasi di rentang waktu yang sama.
 *
 * **Kenapa `AutomaticZenRule`, bukan `setInterruptionFilter`.** Aplikasi dengan
 * `targetSdk` 35 ke atas tidak lagi bisa mengubah keadaan DND global. Panggilan
 * `setInterruptionFilter(INTERRUPTION_FILTER_ALL)` **tidak** mematikan aturan
 * yang tadinya dinyalakan, jadi pola "simpan filter lama, kembalikan saat sesi
 * selesai" salah di Android 15+ (roadmap §3D). Karena itu rule dibuat lewat
 * `addAutomaticZenRule`, dinyalakan dan dimatikan berdasarkan ID yang tersimpan.
 *
 * **DND tidak fail-open.** Kalau proses Qurafy mati di tengah sesi, overlay ikut
 * hilang dengan sendirinya, tapi rule ini **tetap menyala di sistem** — user
 * ditinggalkan dalam keadaan senyap tanpa apa pun di layar yang menjelaskan
 * kenapa. Karena itu [reconcile] wajib dipanggil saat aplikasi dibuka kembali,
 * bukan kerapian opsional.
 *
 * **Breakout mengikuti D-AD-8: alarm dan panggilan berbintang boleh menembus.**
 * Menyenyapkan alarm punya implikasi keselamatan (alarm obat, alarm bangun),
 * jadi fokus tidak sebanding dengan risiko itu.
 */
object FocusDndController {
  private const val TAG = "FocusDndController"

  /** Nama rule yang tampil di daftar Jangan Ganggu milik Pengaturan Android. */
  private const val RULE_NAME = "Sesi baca Qurafy"

  /** Kunci ID rule di penyimpanan bersama `FocusLockManager`. */
  private const val KEY_RULE_ID = "dnd_rule_id"

  /**
   * Kondisi rule. Isinya tidak pernah dilaporkan siapa pun: rule ini dinyalakan
   * dan dimatikan langsung oleh aplikasi, bukan oleh `ConditionProviderService`
   * yang menilai kondisi. Providernya tetap dibutuhkan karena konstruktor
   * `AutomaticZenRule` menuntut `owner` berupa komponen provider.
   */
  private val CONDITION_ID: Uri = Uri.parse("condition://app.qurafy.quran/focus_session")

  /**
   * Izin DND. Diakses user manual di Pengaturan Android, tanpa dialog runtime:
   * ini izin ketiga di fitur ini, dan satu-satunya yang masih menuntut
   * Pengaturan manual setelah Usage Access dibuang (roadmap §3D).
   */
  fun isPolicyAccessGranted(context: Context): Boolean =
    notificationManager(context).isNotificationPolicyAccessGranted()

  /** Benar kalau rule Qurafy ada dan sedang menyala. */
  fun isActive(context: Context): Boolean {
    val id = storedRuleId(context) ?: return false
    if (!isPolicyAccessGranted(context)) return false

    val rule = readRule(context, id) ?: return false
    return rule.isEnabled
  }

  /**
   * Menyalakan rule, membuatnya lebih dulu kalau belum ada.
   *
   * Mengembalikan `false` — bukan melempar — saat izin DND belum ada: DND tidak
   * pernah memblokir sesi (D-AD-7), jadi izin yang belum diberikan bukan
   * kegagalan memasang kunci. Keadaan itu terlihat di baris DND pada kartu
   * status, bukan lewat pesan gagal.
   */
  fun enable(context: Context): Boolean {
    if (!isPolicyAccessGranted(context)) return false

    val manager = notificationManager(context)
    val storedId = storedRuleId(context)

    // ID tersimpan bisa saja sudah tidak ada: user boleh menghapus rule ini dari
    // Pengaturan Android kapan pun. Kalau begitu rule-nya dibuat ulang.
    if (storedId != null && readRule(context, storedId) != null) {
      return setEnabled(context, storedId, enabled = true)
    }

    return try {
      val created = manager.addAutomaticZenRule(buildRule(context))
      if (created == null) {
        false
      } else {
        storeRuleId(context, created)
        true
      }
    } catch (error: Exception) {
      // Rule yang gagal dibuat tidak boleh menjatuhkan sesi baca: overlay tetap
      // jalan, dan baris DND di kartu status melaporkan keadaannya.
      Log.w(TAG, "Rule Jangan Ganggu gagal dibuat.", error)
      false
    }
  }

  /** Mematikan rule berdasarkan ID tersimpan. Aman dipanggil berkali-kali. */
  fun disable(context: Context) {
    val id = storedRuleId(context) ?: return
    setEnabled(context, id, enabled = false)
  }

  /**
   * Menyamakan rule dengan state sesi saat aplikasi dibuka kembali.
   *
   * Satu-satunya jalur yang bisa menemukan sisa: proses Qurafy mati di tengah
   * sesi meninggalkan rule yang tetap menyala, dan tidak ada callback apa pun
   * yang bisa dipakai untuk membereskannya saat itu (roadmap §3D butir 4).
   */
  fun reconcile(context: Context, hasActiveSession: Boolean) {
    if (hasActiveSession) return

    disable(context)
  }

  private fun setEnabled(context: Context, id: String, enabled: Boolean): Boolean {
    val rule = readRule(context, id) ?: return false
    if (rule.isEnabled == enabled) return true

    // Rule dibaca dari sistem, diubah enable-nya, lalu dikembalikan. Membangun
    // rule baru di sini akan menghapus `ZenPolicy` dan kondisi yang sudah
    // tersimpan di sistem.
    rule.setEnabled(enabled)

    return try {
      notificationManager(context).updateAutomaticZenRule(id, rule)
    } catch (error: Exception) {
      Log.w(TAG, "Rule Jangan Ganggu gagal diubah jadi $enabled.", error)
      false
    }
  }

  /**
   * Rule-nya dibaca dari sistem, bukan disusun ulang dari ingatan.
   *
   * Tanpa izin DND, `getAutomaticZenRule` melempar `SecurityException`: keadaan
   * itu normal (user mencabut izinnya), bukan kegagalan yang perlu terlihat.
   */
  private fun readRule(context: Context, id: String): AutomaticZenRule? = try {
    notificationManager(context).getAutomaticZenRule(id)
  } catch (error: SecurityException) {
    Log.w(TAG, "Rule Jangan Ganggu tidak bisa dibaca.", error)
    null
  }

  private fun buildRule(context: Context): AutomaticZenRule {
    val owner = ComponentName(context, FocusDndRuleProvider::class.java)

    // API 29 ke atas menerima ID dan ZenPolicy dari pemanggil. Di bawah itu
    // keduanya belum ada, jadi rule dibangun dengan konstruktor lama dan
    // kebijakan breakout-nya mengikuti bawaan mode Prioritas (D-AD-8).
    return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
      AutomaticZenRule(
        RULE_NAME,
        owner,
        null,
        CONDITION_ID,
        breakoutPolicy(),
        NotificationManager.INTERRUPTION_FILTER_PRIORITY,
        true,
      )
    } else {
      @Suppress("DEPRECATION")
      AutomaticZenRule(
        RULE_NAME,
        owner,
        CONDITION_ID,
        NotificationManager.INTERRUPTION_FILTER_PRIORITY,
        true,
      )
    }
  }

  /**
   * Kebijakan breakout D-AD-8: alarm dan panggilan dari kontak berbintang tetap
   * menembus. Kategori lain tidak disebut, dan yang tidak disebut tidak lolos
   * selama filternya Prioritas — jadi pesan dan email tetap senyap.
   */
  private fun breakoutPolicy(): ZenPolicy = ZenPolicy.Builder()
    .allowAlarms(true)
    .allowCalls(ZenPolicy.PEOPLE_TYPE_STARRED)
    .build()

  private fun storedRuleId(context: Context): String? =
    FocusLockManager.prefs(context).getString(KEY_RULE_ID, null)

  private fun storeRuleId(context: Context, id: String) {
    FocusLockManager.prefs(context).edit().putString(KEY_RULE_ID, id).apply()
  }

  private fun notificationManager(context: Context): NotificationManager =
    context.applicationContext.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
}
