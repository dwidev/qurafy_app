import '../../share_card_data.dart';

/// Nama subjek kartu: label sumber ayat, atau "Sesi tilawah".
String shareCardSubjectLabel(
  ShareCardSubject subject,
  ShareCardVerseData data,
) => subject == ShareCardSubject.verse ? data.sourceLabel : 'Sesi tilawah';
