package id.qurafy.app.focuslock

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
import id.qurafy.app.MainActivity
import id.qurafy.app.R

/**
 * Penjaga fokus Android: service yang hidup selama sesi baca berlangsung,
 * membaca aplikasi terdepan tiap 500 ms, lalu menutupnya dengan overlay kalau
 * aplikasi itu ada di daftar kunci.
 *
 * Service ini harus hidup di luar siklus hidup Activity: tanpa itu penjaganya
 * mati begitu pengguna keluar dari Qurafy, tepat saat penjagaan dibutuhkan.
 * Karena itu ia foreground service dengan notifikasi tetap, dan
 * `android:stopWithTask="false"` supaya tidak ikut mati saat task dilepas
 * (D-AD-5).
 *
 * Sifatnya fail-open: kalau proses Qurafy mati, penjagaan hilang tanpa
 * peringatan. Itu batas yang diterima di roadmap §2 dan berbeda dari iOS yang
 * fail-closed.
 */
class FocusGuardService : Service() {
  private val handler = Handler(Looper.getMainLooper())
  private lateinit var detector: ForegroundAppDetector

  /** Daftar package yang dikunci, dibaca sekali saat service mulai. */
  private var blockedPackages: List<String> = emptyList()

  private val poll = object : Runnable {
    override fun run() {
      watchForegroundApp()
      handler.postDelayed(this, POLL_INTERVAL_MS)
    }
  }

  override fun onCreate() {
    super.onCreate()
    detector = UsageStatsForegroundAppDetector(applicationContext)

    // Notifikasi wajib dipasang sebelum service dianggap hidup: sistem
    // mematikan service yang tidak memanggil ini dalam beberapa detik.
    startInForeground()
  }

  override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
    blockedPackages = FocusLockManager.blockedPackages(applicationContext)

    // Tanpa daftar kunci tidak ada yang perlu dijaga. Service dimatikan lagi
    // supaya tidak ada notifikasi tetap yang tidak mewakili apa pun.
    if (blockedPackages.isEmpty()) {
      stopSelf()
      return START_NOT_STICKY
    }

    FocusLockManager.setGuardRunning(true)
    handler.removeCallbacks(poll)
    handler.post(poll)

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
    handler.removeCallbacks(poll)
    FocusOverlay.hide()
    FocusLockManager.setGuardRunning(false)
    super.onDestroy()
  }

  override fun onBind(intent: Intent?): IBinder? = null

  private fun watchForegroundApp() {
    // Jaring pengaman kalau Activity mati tanpa lewat `onTaskRemoved` — misalnya
    // saat sistem membunuh Activity untuk menghemat memori.
    if (!FocusLockManager.isHostAlive()) {
      stopSelf()
      return
    }

    val foreground = detector.currentForegroundPackage()
    if (foreground != null && blockedPackages.contains(foreground)) {
      FocusOverlay.show(this, foreground)
    } else {
      FocusOverlay.hide()
    }
  }

  private fun startInForeground() {
    val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
      val channel = NotificationChannel(
        CHANNEL_ID,
        "Penjaga fokus",
        // IMPORTANCE_LOW: notifikasi ini penanda, bukan pemberitahuan yang
        // perlu berbunyi di tengah sesi baca.
        NotificationManager.IMPORTANCE_LOW,
      ).apply {
        description = "Muncul selama aplikasi pilihanmu dikunci saat sesi baca."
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

    return builder
      .setSmallIcon(R.drawable.ic_focus_lock)
      .setContentTitle("Kunci aplikasi sedang aktif")
      .setContentText("Sesi baca sedang berjalan. Aplikasi pilihanmu dikunci sampai sesi selesai.")
      .setContentIntent(openApp)
      .setOngoing(true)
      .setShowWhen(false)
      .build()
  }

  companion object {
    private const val CHANNEL_ID = "focus_lock_guard"
    private const val NOTIFICATION_ID = 4101
    private const val POLL_INTERVAL_MS = 500L

    fun start(context: Context) {
      val intent = Intent(context, FocusGuardService::class.java)
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
        context.startForegroundService(intent)
      } else {
        context.startService(intent)
      }
    }

    fun stop(context: Context) {
      context.stopService(Intent(context, FocusGuardService::class.java))
    }
  }
}
