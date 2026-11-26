package app.qurafy.quran.liveactivity

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import app.qurafy.quran.MainActivity
import app.qurafy.quran.R

/**
 * Pembangun notifikasi Live Activity Android — padanan `LockScreenLiveActivityView`
 * di `ios/QurafyWidgets/QurafyLiveActivityWidget.swift`.
 *
 * Notifikasi ini adalah pengganti paling dekat yang dimiliki Android untuk Live
 * Activity iOS: satu kartu persisten yang muncul di lock screen dan bergerak
 * mengikuti sesi baca. Bedanya satu: iOS punya `Text(timerInterval:)` yang
 * menghitung di System Clock, sedangkan Android memakai `setUsesChronometer`.
 * Keduanya sama-sama menghitung di sisi sistem, jadi tidak ada satu pun yang
 * perlu membangunkan aplikasi tiap detik untuk memperbarui tampilannya.
 *
 * Token warna mengikuti `docs/design-system.md` §2 — `accent` hijau sebagai
 * warna notifikasi, abu `muted` untuk nada state dijeda. Notifikasi Android
 * sendiri tidak sepenuhnya bisa dikuasai warnanya (vendor lock screen sering
 * menimpanya), jadi yang dijaga di sini adalah strukturnya: judul plan, badge
 * hari, timer, status, dan target.
 *
 * Pemakaian `Notification.Builder` platform, bukan `NotificationCompat`,
 * mengikuti `FocusGuardService`: tidak ada dependency baru yang perlu
 * ditambahkan, dan guard versi memang sudah dibutuhkan untuk API 26+.
 */
internal object ReadingTimerNotification {
  const val CHANNEL_ID = "reading_timer"

  /**
   * ID notifikasi tetap. Satu sesi = satu notifikasi, dan memperbaruinya berarti
   * membangun ulang dengan ID yang sama — bukan menumpuk kartu baru tiap
   * start/pause/resume, sama seperti `LiveActivityManager` iOS yang menutup
   * activity lama sebelum membuka yang baru.
   */
  const val NOTIFICATION_ID = 4201

  /** `setWhen` + chronometer memakai satuan dinding waktu, bukan hitung mundur. */
  private const val COUNT_DOWN = false

  /** `accent` dari docs/design-system.md §2. */
  private const val ACCENT_GREEN = 0xFF16A34A.toInt()

  private const val GROUP_KEY = "app.qurafy.quran.READING_TIMER"
  private const val REQUEST_CODE = 4201

  fun ensureChannel(context: Context) {
    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return

    val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
    if (manager.getNotificationChannel(CHANNEL_ID) != null) return

    val channel = NotificationChannel(
      CHANNEL_ID,
      "Timer Membaca",
      // IMPORTANCE_LOW: kartu ini menampilkan status berjalan, bukan pengumuman
      // yang perlu berbunyi. Suara di tengah sesi tilawah justru mengganggu.
      // Kartu tetap muncul di lock screen karena visibilitasnya PUBLIC, terpisah
      // dari tingkat kepentingannya.
      NotificationManager.IMPORTANCE_LOW,
    ).apply {
      description = "Timer sesi membaca mushaf fisik."
      setShowBadge(false)
      // Tidak ada suara dan tidak ada getaran: yang berubah tiap update hanyalah
      // angka yang sedang berjalan.
      enableVibration(false)
      setSound(null, null)
    }

    manager.createNotificationChannel(channel)
  }

  /**
   * Membangun kartu notifikasi untuk satu state sesi.
   *
   * Bentuknya sengaja datar — judul, satu baris status, dan teks panjang yang
   * di-expand memuat detail target. Lock screen Android hanya memberi ruang
   * beberapa baris, jadi yang paling penting (judul plan dan timer) diletakkan
   * di bagian yang selalu terlihat, sementara target surah→ayat masuk ke
   * `BigTextStyle` yang muncul saat kartu ditarik.
   */
  fun build(
    context: Context,
    attributes: ReadingTimerAttributes,
    state: ReadingTimerState,
  ): Notification {
    val title = attributes.planTitle.ifBlank { ReadingTimerAttributes.DEFAULT_PLAN_TITLE }
    val statusText = if (state.isPlaying) "Fokus tilawah" else "Sesi dijeda"
    val subtitle = "${attributes.dayInfo} • $statusText"

    val builder = platformBuilder(context)
      .setSmallIcon(R.drawable.ic_reading_timer)
      .setContentTitle(title)
      .setContentText(subtitle)
      .setStyle(Notification.BigTextStyle().bigText("$subtitle\n${attributes.targetText()}"))
      // Wajib bagi Live Activity: kartu harus bertahan selama sesi, tidak bisa
      // di-swipe user. Inilah yang membuatnya terasa seperti status berjalan,
      // bukan pemberitahuan sesaat.
      .setOngoing(true)
      // PUBLIC: isi kartu tetap terlihat di lock screen tanpa perlu membuka kunci
      // — persis perilaku Live Activity iOS. Isinya sendiri tidak sensitif,
      // hanya judul plan dan target bacaan.
      .setVisibility(Notification.VISIBILITY_PUBLIC)
      .setCategory(Notification.CATEGORY_STATUS)
      .setOnlyAlertOnce(true)
      .setContentIntent(openAppIntent(context))
      .setColor(ACCENT_GREEN)

    // Kartu ini bagian dari grup notifikasi aplikasi; tanpa ini sebagian
    // perangkat menggabungkannya dengan notifikasi penjaga fokus dan
    // menyembunyikan salah satunya.
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
      builder.setGroup(GROUP_KEY)
    }

    applyTimer(builder, state)
    applyLiveUpdate(builder)

    return builder.build()
  }

  /**
   * Memasang timer pada kartu.
   *
   * Sesi berjalan memakai chronometer: sistem yang menambah angkanya sendiri,
   * jadi tidak ada update notifikasi per detik dan tidak ada baterai yang
   * terbakar — sama seperti `Text(timerInterval:)` di iOS. Sesi dijeda tidak
   * punya acuan waktu yang bergerak, jadi angka beku ditulis apa adanya.
   */
  private fun applyTimer(
    builder: Notification.Builder,
    state: ReadingTimerState,
  ) {
    if (state.isPlaying && state.activeStartTimeMillis != null) {
      builder
        .setWhen(state.activeStartTimeMillis)
        .setUsesChronometer(true)
        .setShowWhen(true)

      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
        builder.setChronometerCountDown(COUNT_DOWN)
      }
    } else {
      builder
        .setUsesChronometer(false)
        .setShowWhen(false)
        .setWhen(0L)
        // Durasi beku menerima tempat yang sama dengan chronometer: baris
        // paling kanan pada kartu, tempat mata sudah terbiasa mencarinya.
        .setSubText(formatDuration(state.pausedElapsedSeconds))
    }
  }

  /**
   * Meminta kartu dipromosikan menjadi chip "Live Updates" di status bar.
   *
   * Inilah padanan paling dekat dengan Dynamic Island di iOS. Android 16 (API
   * 36) menyediakannya lewat `Notification.Builder.setRequestPromotedOngoing`,
   * tapi SDK stabil yang dipakai proyek ini (`compileSdkVersion = 36`) belum
   * mengekspos method-nya di stub — hanya SDK preview yang punya. Karena itu
   * pemanggilannya dilakukan lewat refleksi, bukan dengan menaikkan `compileSdk`
   * ke SDK preview: menaikkan itu mengubah baseline build seluruh proyek demi
   * satu baris opsional.
   *
   * Di perangkat yang tidak mendukung, pemanggilan ini tidak melakukan apa-apa
   * dan kartunya tetap tampil sebagai notifikasi persisten biasa — jalur yang
   * sama dengan Android 15 ke bawah.
   */
  private fun applyLiveUpdate(builder: Notification.Builder) {
    try {
      val method = Notification.Builder::class.java.getMethod(
        "setRequestPromotedOngoing",
        Boolean::class.javaPrimitiveType,
      )
      method.invoke(builder, true)
    } catch (error: ReflectiveOperationException) {
      // Tidak didukung di versi ini: bukan kegagalan, hanya jalur lama.
    }
  }

  private fun platformBuilder(context: Context): Notification.Builder =
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
      Notification.Builder(context, CHANNEL_ID)
    } else {
      @Suppress("DEPRECATION")
      Notification.Builder(context)
    }

  private fun openAppIntent(context: Context): PendingIntent {
    val intent = Intent(context, MainActivity::class.java).addFlags(
      Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP,
    )

    return PendingIntent.getActivity(
      context,
      REQUEST_CODE,
      intent,
      PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )
  }

  /** `mm:ss`, sama dengan `formatDuration` di widget iOS. */
  private fun formatDuration(totalSeconds: Int): String {
    val safeSeconds = totalSeconds.coerceAtLeast(0)
    val minutes = safeSeconds / 60
    val seconds = safeSeconds % 60
    return "%02d:%02d".format(minutes, seconds)
  }
}
