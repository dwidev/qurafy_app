import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/services/audio/quran_audio_player_service.dart';
import 'package:qurafy_app/core/services/audio/quran_word_audio_player_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'QuranAudioPlayerService dapat diinisialisasi tanpa recursion error',
    () {
      final service = QuranAudioPlayerService();
      expect(service.player, isNotNull);
      expect(service.currentPlaylistVerses, isEmpty);
      service.dispose();
    },
  );

  test('QuranWordAudioPlayerService dapat diinisialisasi dengan benar', () {
    final service = QuranWordAudioPlayerService();
    expect(service.player, isNotNull);
    service.dispose();
  });
}
