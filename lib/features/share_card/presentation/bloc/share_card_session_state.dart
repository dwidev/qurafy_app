import '../../domain/entities/share_card_data.dart';

/// Keadaan pemuatan ringkasan kartu bagikan.
sealed class ShareCardSessionState {
  const ShareCardSessionState();
}

final class ShareCardSessionLoading extends ShareCardSessionState {
  const ShareCardSessionLoading();
}

final class ShareCardSessionLoaded extends ShareCardSessionState {
  final ShareCardSessionData data;

  const ShareCardSessionLoaded(this.data);
}

final class ShareCardSessionFailed extends ShareCardSessionState {
  final String message;

  const ShareCardSessionFailed(this.message);
}
