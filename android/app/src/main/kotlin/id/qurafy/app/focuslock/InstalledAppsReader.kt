package id.qurafy.app.focuslock

import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.content.pm.ResolveInfo
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.os.Build
import android.util.Base64
import java.io.ByteArrayOutputStream

/**
 * Membaca aplikasi yang bisa diluncurkan user, untuk layar pemilihan di Dart.
 *
 * Hanya aplikasi yang punya launcher yang dibaca: itu batas yang sama dengan
 * yang bisa dilihat user, dan membuang layanan latar belakang dari daftar.
 *
 * Ikon dikirim sebagai PNG base64 kecil. Dart merendernya lewat `Image.memory`,
 * dan ikon ukuran penuh membuat payload channel membengkak tanpa beda yang
 * terlihat di layar.
 */
object InstalledAppsReader {
  private const val ICON_SIZE_PX = 96

  fun read(context: Context): List<Map<String, Any?>> {
    val packageManager = context.packageManager
    val resolved = queryLauncherActivities(
      packageManager,
      Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER),
    )

    val seen = HashSet<String>()
    val apps = ArrayList<Map<String, Any?>>(resolved.size)

    for (info in resolved) {
      val activityInfo = info.activityInfo ?: continue
      val packageName = activityInfo.packageName
      // Satu package bisa punya beberapa activity launcher; picker bekerja
      // dengan package name, jadi entri kedua dan seterusnya dibuang.
      if (!seen.add(packageName)) continue

      apps.add(
        mapOf(
          "packageName" to packageName,
          "label" to label(packageManager, info, packageName),
          "iconPngBase64" to encodeIcon(packageManager, info),
          "isSystem" to isSystemApp(activityInfo.applicationInfo),
        ),
      )
    }

    apps.sortBy { (it["label"] as? String)?.lowercase().orEmpty() }
    return apps
  }

  private fun queryLauncherActivities(
    packageManager: PackageManager,
    intent: Intent,
  ): List<ResolveInfo> =
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
      packageManager.queryIntentActivities(intent, PackageManager.ResolveInfoFlags.of(0L))
    } else {
      @Suppress("DEPRECATION")
      packageManager.queryIntentActivities(intent, 0)
    }

  private fun label(
    packageManager: PackageManager,
    info: ResolveInfo,
    fallback: String,
  ): String =
    try {
      info.loadLabel(packageManager).toString().ifBlank { fallback }
    } catch (error: Exception) {
      fallback
    }

  /**
   * Ikon yang gagal dibaca bukan alasan menghilangkan barisnya: Dart punya
   * tampilan cadangan untuk nilai `null`.
   */
  private fun encodeIcon(packageManager: PackageManager, info: ResolveInfo): String? =
    try {
      val bitmap = toBitmap(info.loadIcon(packageManager))
      val scaled = if (bitmap.width > ICON_SIZE_PX || bitmap.height > ICON_SIZE_PX) {
        Bitmap.createScaledBitmap(bitmap, ICON_SIZE_PX, ICON_SIZE_PX, true)
      } else {
        bitmap
      }

      val stream = ByteArrayOutputStream()
      scaled.compress(Bitmap.CompressFormat.PNG, 100, stream)
      Base64.encodeToString(stream.toByteArray(), Base64.NO_WRAP)
    } catch (error: Exception) {
      null
    }

  private fun toBitmap(drawable: Drawable): Bitmap {
    if (drawable is BitmapDrawable && drawable.bitmap != null) return drawable.bitmap

    val width = if (drawable.intrinsicWidth > 0) drawable.intrinsicWidth else ICON_SIZE_PX
    val height = if (drawable.intrinsicHeight > 0) drawable.intrinsicHeight else ICON_SIZE_PX
    val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
    val canvas = Canvas(bitmap)
    drawable.setBounds(0, 0, canvas.width, canvas.height)
    drawable.draw(canvas)
    return bitmap
  }

  private fun isSystemApp(applicationInfo: ApplicationInfo?): Boolean {
    val flags = applicationInfo?.flags ?: return false
    return (flags and (ApplicationInfo.FLAG_SYSTEM or ApplicationInfo.FLAG_UPDATED_SYSTEM_APP)) != 0
  }
}
