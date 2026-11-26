package app.qurafy.quran.liveactivity

import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.util.Log

/**
 * Service yang memegang notifikasi Live Activity tetap hidup.
 *
 * Android menuntut notifikasi yang bertahan lama dimiliki sebuah foreground
 * service; tanpa itu sistem menyapu notifikasi begitu proses aplikasi dianggap
 * tidak aktif — dan justru saat itulah kartu timer paling dibutuhkan (layar
 * terkunci, aplikasi di belakang). Jadi service ini bukan pilihan desain,
 * melainkan syarat teknis, sama seperti `FocusGuardService` untuk penjaga fokus.
 *
 * Yang dikerjakannya hanya satu: memasang notifikasi dari state yang dikirim
 * `LiveActivityManager`, lalu menutup dirinya saat perintah berhenti datang.
 * Semua keputusan sesi (kapan mulai, kapan dijeda, kapan selesai) tetap ada di
 * manager; service ini tidak pernah menyimpulkan apa pun sendiri.
 *
 * Tidak di-restart otomatis: setelah proses mati, sesi bacanya juga sudah tidak
 * ada, jadi service yang hidup kembali hanya akan menggantung tanpa notifikasi
 * yang bisa dibangun.
 */
class LiveActivityService : Service() {
  override fun onCreate() {
    super.onCreate()

    // Kanal wajib ada sebelum notifikasi pertama dipasang. Dipastikan di sini,
    // bukan di pemanggil, supaya service tetap bisa hidup kalau dipanggil ulang
    // setelah proses dilepas sistem.
    ReadingTimerNotification.ensureChannel(this)
  }

  override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
    when (intent?.action) {
      ACTION_UPDATE -> publishFromIntent(intent)
      ACTION_STOP -> {
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
      }
    }

    return START_NOT_STICKY
  }

  override fun onBind(intent: Intent?): IBinder? = null

  private fun publishFromIntent(intent: Intent) {
    val attributes = intent.readAttributes() ?: return
    val state = intent.readState() ?: return

    val notification = ReadingTimerNotification.build(this, attributes, state)

    try {
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
        startForeground(
          ReadingTimerNotification.NOTIFICATION_ID,
          notification,
          ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE,
        )
      } else {
        startForeground(ReadingTimerNotification.NOTIFICATION_ID, notification)
      }
    } catch (error: Exception) {
      // Android 12 ke atas melarang memulai foreground service dari latar
      // belakang. Pemanggilnya selalu Qurafy yang sedang di depan layar, jadi
      // kegagalan di sini berarti ada yang tidak beres — dan itu dicatat, bukan
      // disembunyikan. Kartu notifikasi tetap terpasang lewat `notify` di
      // pemanggil supaya sesi tidak diam-diam kehilangan penandanya.
      Log.w(TAG, "Live Activity gagal naik ke foreground.", error)
    }
  }

  companion object {
    private const val TAG = "LiveActivityService"

    private const val ACTION_UPDATE = "app.qurafy.quran.liveactivity.UPDATE"
    private const val ACTION_STOP = "app.qurafy.quran.liveactivity.STOP"

    private const val EXTRA_SCHEDULE_ID = "scheduleId"
    private const val EXTRA_PLAN_TITLE = "planTitle"
    private const val EXTRA_DAY_INFO = "dayInfo"
    private const val EXTRA_START_SURAH_NAME = "startSurahName"
    private const val EXTRA_START_VERSE = "startVerse"
    private const val EXTRA_END_SURAH_NAME = "endSurahName"
    private const val EXTRA_END_VERSE = "endVerse"
    private const val EXTRA_START_TIME_MILLIS = "startTimeMillis"

    private const val EXTRA_IS_PLAYING = "isPlaying"
    private const val EXTRA_PAUSED_ELAPSED_SECONDS = "pausedElapsedSeconds"
    private const val EXTRA_ACTIVE_START_TIME_MILLIS = "activeStartTimeMillis"
    private const val EXTRA_TARGET_TITLE = "targetTitle"

    /** Memasang atau memperbarui kartu dengan state terbaru. */
    fun start(
      context: Context,
      attributes: ReadingTimerAttributes,
      state: ReadingTimerState,
    ) {
      val intent = Intent(context, LiveActivityService::class.java)
        .setAction(ACTION_UPDATE)
        .putExtra(EXTRA_SCHEDULE_ID, attributes.scheduleId)
        .putExtra(EXTRA_PLAN_TITLE, attributes.planTitle)
        .putExtra(EXTRA_DAY_INFO, attributes.dayInfo)
        .putExtra(EXTRA_START_SURAH_NAME, attributes.startSurahName)
        .putExtra(EXTRA_START_VERSE, attributes.startVerse)
        .putExtra(EXTRA_END_SURAH_NAME, attributes.endSurahName)
        .putExtra(EXTRA_END_VERSE, attributes.endVerse)
        .putExtra(EXTRA_START_TIME_MILLIS, attributes.startTimeMillis)
        .putExtra(EXTRA_IS_PLAYING, state.isPlaying)
        .putExtra(EXTRA_PAUSED_ELAPSED_SECONDS, state.pausedElapsedSeconds)
        .putExtra(EXTRA_TARGET_TITLE, state.targetTitle)
        // Nullable dikirim sebagai sentinel: `putExtra(Long)` tidak menerima null,
        // jadi nilai 0 dipakai untuk "tidak ada acuan waktu" (state dijeda).
        .putExtra(EXTRA_ACTIVE_START_TIME_MILLIS, state.activeStartTimeMillis ?: 0L)

      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
        context.startForegroundService(intent)
      } else {
        context.startService(intent)
      }
    }

    /** Melepas kartu dan menghentikan service. */
    fun stop(context: Context) {
      val intent = Intent(context, LiveActivityService::class.java).setAction(ACTION_STOP)
      context.stopService(intent)
    }

    private fun Intent.readAttributes(): ReadingTimerAttributes? {
      val scheduleId = getStringExtra(EXTRA_SCHEDULE_ID) ?: return null

      return ReadingTimerAttributes(
        scheduleId = scheduleId,
        planTitle = getStringExtra(EXTRA_PLAN_TITLE).orEmpty(),
        dayInfo = getStringExtra(EXTRA_DAY_INFO).orEmpty(),
        startSurahName = getStringExtra(EXTRA_START_SURAH_NAME).orEmpty(),
        startVerse = getIntExtra(EXTRA_START_VERSE, 0),
        endSurahName = getStringExtra(EXTRA_END_SURAH_NAME).orEmpty(),
        endVerse = getIntExtra(EXTRA_END_VERSE, 0),
        startTimeMillis = getLongExtra(EXTRA_START_TIME_MILLIS, 0L),
      )
    }

    private fun Intent.readState(): ReadingTimerState? {
      val activeStartTimeMillis = getLongExtra(EXTRA_ACTIVE_START_TIME_MILLIS, 0L)

      return ReadingTimerState(
        isPlaying = getBooleanExtra(EXTRA_IS_PLAYING, false),
        pausedElapsedSeconds = getIntExtra(EXTRA_PAUSED_ELAPSED_SECONDS, 0),
        activeStartTimeMillis = activeStartTimeMillis.takeIf { it > 0 },
        targetTitle = getStringExtra(EXTRA_TARGET_TITLE).orEmpty(),
      )
    }
  }
}
