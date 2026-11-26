package app.qurafy.quran.focuslock

import android.net.Uri
import android.service.notification.ConditionProviderService

/**
 * Pemilik rule Jangan Ganggu milik Qurafy.
 *
 * `AutomaticZenRule` menuntut `owner` berupa `ComponentName` dari sebuah
 * `ConditionProviderService`, jadi kelas ini ada karena bentuk API itu — bukan
 * karena Qurafy punya kondisi yang perlu dinilai (roadmap §3D). Rule-nya
 * dinyalakan dan dimatikan langsung oleh [FocusDndController] saat sesi baca
 * mulai dan selesai, tanpa menunggu kondisi apa pun.
 *
 * Karena itu tidak ada `notifyCondition` di sini: melaporkan kondisi `false`
 * justru akan mematikan rule yang sengaja dinyalakan, dan melaporkan `true`
 * permanen berarti berbohong soal kondisi yang tidak pernah dinilai.
 */
class FocusDndRuleProvider : ConditionProviderService() {
  override fun onConnected() = Unit

  override fun onSubscribe(conditionId: Uri) = Unit

  override fun onUnsubscribe(conditionId: Uri) = Unit
}
