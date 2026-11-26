package app.qurafy.quran.focuslock

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import app.qurafy.quran.MainActivity
import app.qurafy.quran.R

/**
 * Penjaga fokus Android: service yang hidup selama sesi baca berlangsung dan
 * menggambar overlay penutup saat Activity Qurafy tidak lagi di depan.
 *
 * Perannya **menegakkan**, bukan mendeteksi. Sinyalnya datang dari
 * `FocusSessionSignal`, dan service ini hanya menjalankan perintah
 * tampil/sembunyi. Tidak ada polling aplikasi terdepan dan tidak ada daftar
 * blokir: mode kunci menyeluruh menutup semua aplikasi lain (roadmap §3A).
 *
 * Service ini harus hidup di luar siklus hidup Activity: tanpa itu penjaganya
 * mati begitu pengguna keluar dari Qurafy, tepat saat penjagaan dibutuhkan.
 * Karena itu ia foreground service dengan notifikasi tetap, dan
 * `android:stopWithTask="false"` supaya tidak ikut mati saat task dilepas
 * (D-AD-5).
 *
 * Satu-satunya pekerjaan berkala yang tersisa adalah pembacaan keadaan
 * pengecualian — panggilan, layar mati, layar terkunci — dan itu hanya berjalan
 * selama overlay memang diinginkan. Draf lama membaca aplikasi terdepan tiap
 * 500 ms selama sesi, jadi arah baru ini lebih hemat, bukan lebih boros.
 *
 * Sifatnya fail-open: kalau proses Qurafy mati, penjagaan hilang tanpa
 * peringatan. Itu batas yang diterima di roadmap §2 dan berbeda dari iOS yang
 * fail-closed.
 */
class FocusGuardService : Service() {
  private val handler = Handler(Looper.getMainLooper())

  /** Sesi baca hidup: service ini dinyalakan untuk menjaga, bukan sekadar hidup. */
  private var sessionActive = false

  /** Overlay memang seharusnya tampil; pengecualian hanya menahannya sementara. */
  private var overlayWanted = false

  private val checkExceptions = object : Runnable {
    override fun run() {
      if (!overlayWanted) return

      reconcileOverlay()
      handler.postDelayed(this, EXCEPTION_CHECK_INTERVAL_MS)
    }
  }

  override fun onCreate() {
    super.onCreate()
    instance = this

    // Notifikasi wajib dipasang sebelum service dianggap hidup: sistem
    // mematikan service yang tidak memanggil ini dalam beberapa detik.
    startInForeground()
  }

  override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
    if (intent?.action == ACTION_START) beginSession()

    // Tidak pernah di-restart otomatis: setelah proses mati, sesi bacanya juga
    // sudah tidak ada, jadi penjaga yang hidup kembali justru menggantung.
    return START_NOT_STICKY
  }

  override fun onTaskRemoved(rootIntent: Intent?) {
    // Qurafy dilepas dari daftar task: Activity-nya ikut mati, jadi sesi baca
    // sudah selesai dan penjagaan tidak lagi punya alasan untuk hidup (D-AD-5).
    stopSelf()
    super.onTaskRemoved(rootIntent)
  }

  override fun onDestroy() {
    handler.removeCallbacks(checkExceptions)
    overlayWanted = false
    sessionActive = false
    FocusOverlay.hide()
    FocusSessionSignal.reset()
    // Penjaga mati berarti sesinya sudah tidak dijaga, jadi DND tidak boleh
    // tinggal menyala: berbeda dari overlay yang hilang sendiri, rule DND
    // bertahan di sistem dan meninggalkan ponsel senyap tanpa penjelasan
    // (roadmap §3D).
    FocusDndController.disable(this)
    FocusLockManager.setGuardRunning(false)
    instance = null
    super.onDestroy()
  }

  override fun onBind(intent: Intent?): IBinder? = null

  private fun beginSession() {
    sessionActive = true
    FocusLockManager.setGuardRunning(true)
  }

  /**
   * Perintah tampil dari `FocusSessionSignal`. Diabaikan kalau tidak ada sesi
   * hidup: sinyal siklus hidup menyala juga di luar sesi, dan penjaga yang tidak
   * menjaga tidak boleh menggambar apa pun.
   */
  fun requestOverlay() {
    if (!sessionActive) return

    overlayWanted = true
    handler.removeCallbacks(checkExceptions)
    handler.post(checkExceptions)
  }

  fun releaseOverlay() {
    overlayWanted = false
    handler.removeCallbacks(checkExceptions)
    FocusOverlay.hide()
  }

  private fun reconcileOverlay() {
    // Jaring pengaman kalau Activity mati tanpa lewat `onTaskRemoved` — misalnya
    // saat sistem membunuh Activity untuk menghemat memori.
    if (!FocusLockManager.isHostAlive()) {
      stopSelf()
      return
    }

    // Panggilan masuk, layar mati, dan layar terkunci menahan overlay (§3B).
    // Menutupi layar panggilan masuk dengan overlay adalah bahaya nyata, bukan
    // gangguan kosmetik.
    if (FocusSessionSignal.isGuardSuppressed(this)) {
      FocusOverlay.hide()
      return
    }

    FocusOverlay.show(this)
  }

  private fun startInForeground() {
    val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
      val channel = NotificationChannel(
        CHANNEL_ID,
        "Kunci Aplikasi",
        // IMPORTANCE_LOW: notifikasi ini penanda, bukan pemberitahuan yang
        // perlu berbunyi di tengah sesi baca.
        NotificationManager.IMPORTANCE_LOW,
      ).apply {
        description = "Muncul selama sesi baca. Sekaligus jalan keluar darurat."
        setShowBadge(false)
      }
      manager.createNotificationChannel(channel)
    }

    val notification = buildNotification()

    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
      startForeground(NOTIFICATION_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
    } else {
      startForeground(NOTIFICATION_ID, notification)
    }
  }

  private fun buildNotification(): Notification {
    val openApp = PendingIntent.getActivity(
      this,
      0,
      Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
      PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )

    // Ikon kecil notifikasi digambar dari kanal alpha-nya saja, jadi gembok
    // hijau di `ic_focus_lock` tampil sebagai siluet putih — bentuknya tetap
    // terbaca, warnanya memang tidak bisa dipertahankan di sini.
    val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
      Notification.Builder(this, CHANNEL_ID)
    } else {
      @Suppress("DEPRECATION")
      Notification.Builder(this)
    }

    // Notifikasi ini tidak bisa disembunyikan (§2 batasan 4), jadi ia bukan
    // sekadar penanda: ia satu-satunya jalan keluar darurat kalau overlay
    // ternyata menutupi Pengaturan (§3C). Teksnya harus menyatakan itu,
    // bukan sekadar mengumumkan bahwa kuncinya aktif.
    return builder
      .setSmallIcon(R.drawable.ic_focus_lock)
      .setContentTitle("Kunci Aplikasi sedang aktif")
      .setContentText("Sesi baca sedang berjalan. Untuk keluar: tekan lama notifikasi ini, pilih Info aplikasi, lalu Hentikan paksa.")
      .setStyle(
        Notification.BigTextStyle().bigText(
          "Sesi baca sedang berjalan, jadi aplikasi lain dikunci sampai sesi selesai. " +
            "Untuk keluar: tekan lama notifikasi ini, pilih Info aplikasi, lalu Hentikan paksa.",
        ),
      )
      .setContentIntent(openApp)
      .setOngoing(true)
      .setShowWhen(false)
      .build()
  }

  companion object {
    private const val CHANNEL_ID = "focus_lock_guard"
    private const val NOTIFICATION_ID = 4101
    private const val EXCEPTION_CHECK_INTERVAL_MS = 1000L

    private const val ACTION_START = "app.qurafy.quran.focuslock.START"

    /**
     * Service yang sedang hidup, atau `null` kalau tidak ada sesi.
     *
     * Perintah dari `FocusSessionSignal` dikirim langsung ke instance ini, bukan
     * lewat Intent. Intent akan **menyalakan** service yang sudah mati — dan itu
     * berarti notifikasi tetap muncul di luar sesi baca, karena sinyal siklus
     * hidup menyala setiap kali user keluar-masuk aplikasi.
     *
     * Volatil karena ditulis dari `onCreate`/`onDestroy` dan dibaca dari
     * callback siklus hidup.
     */
    @Volatile
    private var instance: FocusGuardService? = null

    fun start(context: Context) {
      val intent = Intent(context, FocusGuardService::class.java).setAction(ACTION_START)
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
        context.startForegroundService(intent)
      } else {
        context.startService(intent)
      }
    }

    fun stop(context: Context) {
      context.stopService(Intent(context, FocusGuardService::class.java))
    }

    fun requestOverlay() = instance?.requestOverlay()

    fun requestHide() = instance?.releaseOverlay()
  }
}
