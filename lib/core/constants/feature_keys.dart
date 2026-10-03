/// Feature keys returned by `GET /api/v1/me/entitlements`.
/// Daftar lengkap sesuai `docs/api-contract.md` §9 (Entitlement feature list)
/// dan `docs/qurafy-subscription-strategy.md` §2.
class FeatureKeys {
  static const analyticsHistory = 'analytics_history';
  static const archiveExport = 'archive_export';
  static const archiveShare = 'archive_share';
  static const reminderWeekend = 'reminder_weekend';
  static const reminderBehind = 'reminder_behind';
  static const reminderCustomSendHour = 'reminder_custom_send_hour';
  static const unlimitedPause = 'unlimited_pause';
  static const unlimitedRecovery = 'unlimited_recovery';
  static const groupKhatamHost = 'group_khatam_host';
  static const weeklyRecap = 'weekly_recap';
  static const backgroundAudio = 'background_audio';
  static const shareCardStyles = 'share_card_styles';
  static const proBadge = 'pro_badge';
  static const priorityFeatureReview = 'priority_feature_review';
}
