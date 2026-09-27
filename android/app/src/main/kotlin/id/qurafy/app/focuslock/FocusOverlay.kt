package id.qurafy.app.focuslock

import android.content.Context
import android.content.Intent
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.util.Log
import android.util.TypedValue
import android.view.Gravity
import android.view.KeyEvent
import android.view.View
import android.view.WindowManager
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView
import id.qurafy.app.MainActivity
import id.qurafy.app.R

/**
 * Overlay penjaga fokus: satu window penuh layar yang menutupi aplikasi yang
 * sedang dikunci, dengan satu tombol kembali ke Qurafy (D-AD-2).
 *
 * Semua method di sini harus dipanggil dari main thread: `WindowManager`
 * menolak operasi dari thread lain, dan pemanggilnya (`FocusGuardService`)
 * memang sudah berjalan di main thread lewat `Handler`.
 *
 * Overlay digambar dengan token `docs/design-system.md` §2 — latar `paper`,
 * judul `ink`, teks sekunder `muted`, ikon `accent`. Tanpa gradient dan tanpa
 * warna merah: overlay ini penanda, bukan peringatan. Komponen ini tidak ada
 * di design system, jadi bentuknya mengikuti sketsa yang sudah dikonfirmasi
 * di `docs/focus-mode-android-roadmap.md` §5 dan tidak diubah di luar itu.
 */
object FocusOverlay {
  private const val TAG = "FocusOverlay"

  private const val PAPER = 0xFFFFFFFF.toInt()
  private const val INK = 0xFF0A0A0A.toInt()
  private const val MUTED = 0xFF737373.toInt()

  private const val SPACE_3_DP = 12
  private const val SPACE_4_DP = 16
  private const val SPACE_6_DP = 24
  private const val SPACE_8_DP = 32
  private const val RADIUS_XL_DP = 12
  private const val ICON_DP = 64
  private const val BUTTON_HEIGHT_DP = 52

  private var overlayView: View? = null

  /** Package yang sedang ditutup overlay. `null` berarti tidak ada overlay. */
  private var blockedPackage: String? = null

  val isShowing: Boolean
    get() = overlayView != null

  /**
   * Memasang overlay untuk `packageName`. Detektor berjalan tiap 500 ms, jadi
   * tanpa penjagaan ini satu aplikasi terblokir bisa memasang puluhan window.
   * Kalau overlay sudah tampil, panggilan berikutnya tidak melakukan apa-apa:
   * isinya tidak bergantung pada aplikasi yang ditutup.
   */
  fun show(context: Context, packageName: String) {
    if (overlayView != null) {
      blockedPackage = packageName
      return
    }

    val appContext = context.applicationContext
    val windowManager = appContext.getSystemService(Context.WINDOW_SERVICE) as WindowManager
    val view = buildView(appContext)

    try {
      windowManager.addView(view, layoutParams())
    } catch (error: Exception) {
      // Izin overlay bisa dicabut user kapan saja di tengah sesi (§2 batasan 5).
      // Kegagalannya dicatat, bukan disembunyikan; penjaga tetap hidup supaya
      // sesi tidak diam-diam kehilangan penegakannya tanpa jejak.
      Log.w(TAG, "Overlay gagal dipasang.", error)
      return
    }

    overlayView = view
    blockedPackage = packageName
  }

  fun hide() {
    val view = overlayView ?: return
    overlayView = null
    blockedPackage = null

    val windowManager = view.context.getSystemService(Context.WINDOW_SERVICE) as WindowManager
    try {
      windowManager.removeView(view)
    } catch (error: Exception) {
      Log.w(TAG, "Overlay gagal dilepas.", error)
    }
  }

  private fun layoutParams(): WindowManager.LayoutParams {
    // `TYPE_APPLICATION_OVERLAY` baru ada di API 26; `TYPE_PHONE` adalah jalur
    // lama untuk API 24–25 (§2 batasan 6). Keduanya sama-sama butuh izin
    // SYSTEM_ALERT_WINDOW.
    val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
      WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
    } else {
      @Suppress("DEPRECATION")
      WindowManager.LayoutParams.TYPE_PHONE
    }

    return WindowManager.LayoutParams(
      WindowManager.LayoutParams.MATCH_PARENT,
      WindowManager.LayoutParams.MATCH_PARENT,
      type,
      // Tanpa FLAG_NOT_FOCUSABLE: window ini harus bisa menerima key event
      // supaya tombol Back tertelan dan tidak menembus ke aplikasi di bawah.
      WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
      PixelFormat.OPAQUE,
    )
  }

  private fun buildView(context: Context): View {
    val root = FrameLayout(context).apply {
      setBackgroundColor(PAPER)
      isClickable = true
      // Menelan sentuhan apa pun: aplikasi di bawah overlay tidak boleh
      // menerima tap yang ditujukan ke overlay.
      setOnClickListener { }
      isFocusable = true
      isFocusableInTouchMode = true
      setOnKeyListener { _, keyCode, _ -> keyCode == KeyEvent.KEYCODE_BACK }
    }

    val column = LinearLayout(context).apply {
      orientation = LinearLayout.VERTICAL
      gravity = Gravity.CENTER
      setPadding(
        context.dp(SPACE_8_DP),
        context.dp(SPACE_8_DP),
        context.dp(SPACE_8_DP),
        context.dp(SPACE_8_DP),
      )
    }

    column.addView(
      ImageView(context).apply {
        setImageResource(R.drawable.ic_focus_lock)
        layoutParams = LinearLayout.LayoutParams(context.dp(ICON_DP), context.dp(ICON_DP))
      },
    )

    column.addView(
      textView(context, "Waktu fokus sedang berjalan", INK, 22f).apply {
        typeface = Typeface.create("sans-serif", Typeface.BOLD)
        gravity = Gravity.CENTER
        layoutParams = columnParams(topMarginDp = SPACE_6_DP)
      },
    )

    column.addView(
      textView(
        context,
        "Selesaikan bacaanmu dulu sebelum membuka aplikasi lain.",
        MUTED,
        15f,
      ).apply {
        gravity = Gravity.CENTER
        layoutParams = columnParams(topMarginDp = SPACE_3_DP)
      },
    )

    column.addView(
      textView(context, "Kembali ke Qurafy", PAPER, 15f).apply {
        typeface = Typeface.create("sans-serif-medium", Typeface.NORMAL)
        gravity = Gravity.CENTER
        background = GradientDrawable().apply {
          setColor(INK)
          cornerRadius = context.dp(RADIUS_XL_DP).toFloat()
        }
        isClickable = true
        isFocusable = true
        setOnClickListener { returnToQurafy(context) }
        layoutParams = columnParams(topMarginDp = SPACE_6_DP).apply {
          width = LinearLayout.LayoutParams.MATCH_PARENT
          height = context.dp(BUTTON_HEIGHT_DP)
        }
      },
    )

    root.addView(
      column,
      FrameLayout.LayoutParams(
        FrameLayout.LayoutParams.MATCH_PARENT,
        FrameLayout.LayoutParams.WRAP_CONTENT,
        Gravity.CENTER,
      ),
    )

    // Fokus harus dipegang root supaya key listener-nya yang menerima Back,
    // bukan tombol di dalamnya.
    root.requestFocus()
    return root
  }

  private fun columnParams(topMarginDp: Int): LinearLayout.LayoutParams =
    LinearLayout.LayoutParams(
      LinearLayout.LayoutParams.MATCH_PARENT,
      LinearLayout.LayoutParams.WRAP_CONTENT,
    ).apply { topMargin = topMarginDp }

  private fun textView(
    context: Context,
    text: String,
    color: Int,
    sizeSp: Float,
  ): TextView =
    TextView(context).apply {
      this.text = text
      setTextColor(color)
      setTextSize(TypedValue.COMPLEX_UNIT_SP, sizeSp)
      setPadding(
        context.dp(SPACE_4_DP),
        context.dp(SPACE_3_DP),
        context.dp(SPACE_4_DP),
        context.dp(SPACE_3_DP),
      )
    }

  private fun returnToQurafy(context: Context) {
    val intent = Intent(context, MainActivity::class.java).addFlags(
      Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP,
    )

    try {
      context.startActivity(intent)
    } catch (error: Exception) {
      Log.w(TAG, "Qurafy gagal dibuka dari overlay.", error)
      return
    }

    // Umpan balik langsung: pengguna tidak perlu menunggu polling berikutnya
    // untuk melihat overlay pergi. Kalau Qurafy ternyata tidak sampai ke depan,
    // poll berikutnya memasangnya lagi.
    hide()
  }

  private fun Context.dp(value: Int): Int =
    (value * resources.displayMetrics.density).toInt()
}
