package app.qurafy.quran.liveactivity

import android.content.Context
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

private const val CHANNEL_NAME = "app.qurafy.quran/live_activity"

/**
 * Jembatan MethodChannel `app.qurafy.quran/live_activity` sisi Android.
 *
 * Nama channel dan nama method sama persis dengan sisi iOS
 * (`ios/Runner/AppDelegate.swift`) supaya `LiveActivityService` di Dart tetap
 * satu pintu. Yang berbeda hanya padanan visualnya: iOS menggambar kartu di
 * Lock Screen lewat ActivityKit, Android memasang notifikasi persisten. Bagi
 * Dart, keduanya sesi yang sama.
 *
 * Argument diparsing dengan longgar di sini — nilai yang hilang jatuh ke default
 * yang sama dengan yang dipakai `ReadingTimerAttributes` iOS — karena satu
 * kegagalan argumen tidak boleh membatalkan sesi baca yang sudah berjalan.
 * Kontrak ketatnya ada di sisi Dart, yang memang satu-satunya pemanggil.
 */
fun setupLiveActivityChannel(messenger: BinaryMessenger, context: Context) {
  val appContext = context.applicationContext

  MethodChannel(messenger, CHANNEL_NAME).setMethodCallHandler { call, result ->
    when (call.method) {
      "startTimer" -> {
        val args = call.arguments as? Map<*, *>
        val scheduleId = args?.get("scheduleId") as? String

        if (scheduleId.isNullOrEmpty()) {
          result.error("INVALID_ARGS", "scheduleId wajib diisi.", null)
          return@setMethodCallHandler
        }

        LiveActivityManager.start(
          context = appContext,
          scheduleId = scheduleId,
          planTitle = args["planTitle"] as? String
            ?: ReadingTimerAttributes.DEFAULT_PLAN_TITLE,
          dayInfo = args["dayInfo"] as? String ?: ReadingTimerAttributes.DEFAULT_DAY_INFO,
          startSurahName = args["startSurahName"] as? String
            ?: ReadingTimerAttributes.DEFAULT_START_SURAH,
          startVerse = (args["startVerse"] as? Number)?.toInt()
            ?: ReadingTimerAttributes.DEFAULT_START_VERSE,
          endSurahName = args["endSurahName"] as? String
            ?: ReadingTimerAttributes.DEFAULT_END_SURAH,
          endVerse = (args["endVerse"] as? Number)?.toInt()
            ?: ReadingTimerAttributes.DEFAULT_END_VERSE,
          startTimeMillis = (args["startTimeMillis"] as? Number)?.toLong()
            ?: System.currentTimeMillis(),
        )
        result.success(true)
      }

      "pauseTimer" -> {
        val args = call.arguments as? Map<*, *> ?: emptyMap<String, Any?>()

        LiveActivityManager.update(
          context = appContext,
          isPlaying = false,
          pausedElapsedSeconds = (args["elapsedSeconds"] as? Number)?.toInt() ?: 0,
          newStartTimeMillis = null,
          targetTitle = args["targetTitle"] as? String ?: "",
        )
        result.success(true)
      }

      "resumeTimer" -> {
        val args = call.arguments as? Map<*, *> ?: emptyMap<String, Any?>()

        LiveActivityManager.update(
          context = appContext,
          isPlaying = true,
          pausedElapsedSeconds = (args["elapsedSeconds"] as? Number)?.toInt() ?: 0,
          newStartTimeMillis = (args["newStartTimeMillis"] as? Number)?.toLong(),
          targetTitle = args["targetTitle"] as? String ?: "",
        )
        result.success(true)
      }

      "endTimer" -> {
        LiveActivityManager.end(appContext)
        result.success(true)
      }

      else -> result.notImplemented()
    }
  }
}
