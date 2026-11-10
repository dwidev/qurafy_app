import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/params/tafsir_route_params.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../../core/widgets/chips/qf_pill.dart';
import '../../domain/entities/tafsir_message.dart';

/// Ruang tafsir satu ayat, dibentuk seperti ruang obrolan.
///
/// Ayat duduk di kartu konteks paling atas, percakapan mengalir di bawahnya,
/// dan composer menetap di dasar layar supaya ruang ini terasa seperti chat —
/// bukan halaman artikel.
class TafsirPage extends StatelessWidget {
  static const String path = '/quran/tafsir';

  /// `null` hanya terjadi bila rute dibuka tanpa data ayat.
  final TafsirRouteParams? params;

  const TafsirPage({super.key, this.params});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final data = params;
    final conversation = data == null
        ? const <TafsirMessage>[]
        : _messagesFor(data);
    final firstIsUser =
        conversation.isNotEmpty &&
        conversation.first.author == TafsirAuthor.user;
    final openingQuestion = firstIsUser ? conversation.first.text : null;
    final firstTafsirIndex = conversation.indexWhere(
      (message) => message.author == TafsirAuthor.tafsir,
    );
    final sources = data != null && data.surah == 1 ? _mockTafsirSources : null;
    final tafsirStartsAt = firstTafsirIndex - (firstIsUser ? 1 : 0);

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, size: 20, color: colors.ink),
          onPressed: () => context.pop(),
        ),
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Tafsir',
              style: typography.heading.copyWith(
                fontSize: 18.0,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
                color: colors.ink,
              ),
            ),
            if (data != null)
              Text(
                'QS ${data.surahName} · Ayat ${data.ayah}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.caption.copyWith(
                  fontSize: 11.5,
                  color: colors.muted,
                ),
              ),
          ],
        ),
      ),
      body: data == null
          ? const _MissingVerse()
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                QurafySpacing.space4,
                QurafySpacing.space2,
                QurafySpacing.space4,
                QurafySpacing.space8,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _VerseContextCard(params: data, question: openingQuestion),
                  const SizedBox(height: QurafySpacing.space6),
                  for (final (index, message)
                      in (firstIsUser ? conversation.skip(1) : conversation)
                          .indexed)
                    Padding(
                      padding: const EdgeInsets.only(
                        bottom: QurafySpacing.space4,
                      ),
                      child: _ChatMessage(
                        message: message,
                        sources: index == tafsirStartsAt ? sources : null,
                      ),
                    ),
                  const _ComingSoonNote(),
                ],
              ),
            ),
    );
  }

  List<TafsirMessage> _messagesFor(TafsirRouteParams params) {
    if (params.surah == 1 && params.ayah == 1) {
      return const [
        TafsirMessage(
          author: TafsirAuthor.user,
          text: 'Boleh jelasin makna ayat ini?',
        ),
        TafsirMessage(author: TafsirAuthor.tafsir, text: _fatihahTafsir),
        TafsirMessage(
          author: TafsirAuthor.user,
          text: 'Kalau versi singkatnya gimana?',
        ),
        TafsirMessage(
          author: TafsirAuthor.tafsir,
          text:
              '• Setiap kegiatan baik dimulai dengan menyebut nama Allah.\n\n'
              '• Kasih sayang Allah mendahului murka-Nya.\n\n'
              '• Menyebut nama Allah adalah pengakuan akan kebutuhan kita '
              'pada-Nya, bukan sekadar lafal pembuka.',
        ),
      ];
    }

    return [
      TafsirMessage(
        author: TafsirAuthor.user,
        text:
            'Apa isi dari tafsir QS ${params.surahName} ayat '
            '${params.ayah}?',
      ),
      const TafsirMessage(
        author: TafsirAuthor.tafsir,
        text:
            'Tafsir lengkap untuk ayat ini belum tersedia di versi ini.\n\n'
            'Ruang ini sudah disiapkan sebagai percakapan: pertanyaan di '
            'kanan, penjelasan di kiri.\n\n'
            'Nanti AI Qurafy yang akan mengisi jawabannya, dan kamu bisa '
            'bertanya lanjutan tanpa berpindah layar.',
      ),
    ];
  }
}

const String _fatihahTafsir =
    'Ayat ini dibuka dengan menyebut nama Allah, Dzat yang Maha '
    'Pengasih dan Maha Penyayang. Memulai bacaan dengan basmalah '
    'menandakan bahwa seluruh aktivitas — termasuk membaca '
    'Al-Qur\'an — disandarkan pada nama-Nya.\n\n'
    'Ar-Rahman dan Ar-Rahim sama-sama menunjuk kasih sayang Allah. '
    'Ar-Rahman mencakup kasih sayang yang luas bagi seluruh '
    'makhluk, sedangkan Ar-Rahim khusus bagi orang-orang beriman '
    'di akhirat.\n\n'
    'Karena itu basmalah bukan pembuka formalitas, melainkan '
    'pengakuan bahwa kita bergantung pada Allah sebelum melangkah.';

/// Satu sumber tafsir: nama mufassir dan isi penjelasannya.
class _TafsirSource {
  final String name;
  final String body;

  const _TafsirSource(this.name, this.body);
}

/// Data contoh sampai endpoint tafsir masuk `docs/api-contract.md`.
/// Urutan menentukan sumber yang aktif saat kartu dibuka.
const List<_TafsirSource> _mockTafsirSources = [
  _TafsirSource(
    'Kemenag',
    'Dengan menyebut nama Allah Yang Maha Pemurah lagi Maha '
        'Penyayang. Kalimat ini menjadi pembuka setiap surah, penanda '
        'bahwa bacaan Al-Qur\'an dilakukan dengan niat ibadah.',
  ),
  _TafsirSource('Ibnu Katsir', _fatihahTafsir),
  _TafsirSource(
    'Al-Muyassar',
    'Aku memulai bacaan dengan nama Allah, memohon pertolongan dan '
        'keberkahan dari-Nya. Ar-Rahman adalah yang luas rahmat-Nya bagi '
        'seluruh makhluk, Ar-Rahim adalah yang rahmat-Nya khusus bagi '
        'orang beriman.',
  ),
  _TafsirSource(
    'Ringkas',
    'Memulai dengan nama Allah, menyandarkan seluruh aktivitas kepada-Nya, '
        'dengan keyakinan bahwa rahmat-Nya mendahului murka-Nya.',
  ),
];

/// Ayat, terjemahan, dan pertanyaan pembuka pengguna dalam satu kartu.
///
/// Nama pengirim dan avatarnya sengaja tinggal di luar kartu supaya kartu ini
/// tetap terbaca sebagai satu konteks ayat, bukan balon chat.
class _VerseContextCard extends StatelessWidget {
  final TafsirRouteParams params;
  final String? question;

  const _VerseContextCard({required this.params, this.question});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QfSurfaceCard(
          radius: 18.0,
          padding: const EdgeInsets.all(QurafySpacing.space4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      params.surahName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: typography.body.copyWith(
                        fontSize: 13.0,
                        fontWeight: FontWeight.w600,
                        color: colors.ink,
                      ),
                    ),
                  ),
                  Text(
                    'Ayat ${params.ayah} · Juz ${params.juz}',
                    style: typography.caption.copyWith(
                      fontSize: 11.5,
                      color: colors.muted,
                    ),
                  ),
                ],
              ),
              if (params.verseText.isNotEmpty) ...[
                const SizedBox(height: QurafySpacing.space3),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    params.verseText,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.right,
                    style: QurafyTypography.getArabicTextStyle(
                      fontSize: 18.0,
                      color: colors.ink,
                    ),
                  ),
                ),
              ],
              if (params.translation.isNotEmpty) ...[
                const SizedBox(height: QurafySpacing.space2),
                Text(
                  params.translation,
                  style: typography.body.copyWith(
                    fontSize: 12.0,
                    height: 1.6,
                    color: colors.muted,
                  ),
                ),
              ],
              if (question != null) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: QurafySpacing.space3,
                  ),
                  child: Container(height: 1, color: colors.edgeSoft),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    question!,
                    textAlign: TextAlign.right,
                    style: typography.body.copyWith(
                      fontSize: 13.5,
                      height: 1.5,
                      color: colors.ink,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (question != null) ...[
          const SizedBox(height: QurafySpacing.space2),
          const Align(
            alignment: Alignment.centerRight,
            child: _MonogramAvatar(label: 'K', size: 24.0),
          ),
        ],
      ],
    );
  }
}

/// Satu balon percakapan: pertanyaan pengguna di kanan, jawaban Qurafy di kiri.
class _ChatMessage extends StatelessWidget {
  final TafsirMessage message;

  /// Sumber tafsir yang bisa dipilih untuk balon ini. `null` = jawaban biasa.
  final List<_TafsirSource>? sources;

  const _ChatMessage({required this.message, this.sources});

  @override
  Widget build(BuildContext context) {
    if (message.author == TafsirAuthor.user) {
      return _UserMessage(text: message.text);
    }
    return _QurafyMessage(text: message.text, sources: sources);
  }
}

/// Pertanyaan lanjutan pengguna, dibentuk sama seperti pertanyaan pembuka:
/// teks rata kanan di dalam kartu, avatar di luar kartu bagian bawah kanan.
class _UserMessage extends StatelessWidget {
  final String text;

  const _UserMessage({required this.text});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        QfSurfaceCard(
          radius: 18.0,
          padding: const EdgeInsets.all(QurafySpacing.space3 + 2),
          child: Text(
            text,
            textAlign: TextAlign.right,
            style: typography.body.copyWith(
              fontSize: 13.5,
              height: 1.5,
              color: context.colors.ink,
            ),
          ),
        ),
        const SizedBox(height: QurafySpacing.space2),
        const _MonogramAvatar(label: 'K', size: 24.0),
      ],
    );
  }
}

/// Jawaban Qurafy. Bila [sources] diisi, isi balon berganti mengikuti sumber
/// tafsir yang dipilih lewat deretan pill di atasnya.
class _QurafyMessage extends StatefulWidget {
  final String text;
  final List<_TafsirSource>? sources;

  const _QurafyMessage({required this.text, this.sources});

  @override
  State<_QurafyMessage> createState() => _QurafyMessageState();
}

class _QurafyMessageState extends State<_QurafyMessage> {
  int _selectedSource = 0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final sources = widget.sources;
    final body = sources == null ? widget.text : sources[_selectedSource].body;
    final paragraphs = body.split('\n\n');

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _QurafyAvatar(size: 24.0),
        const SizedBox(width: QurafySpacing.space2 + 2),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(
                  left: QurafySpacing.space1,
                  bottom: QurafySpacing.space2 - 2,
                ),
                child: _BubbleLabel('Qurafy', isUser: false),
              ),
              QfSurfaceCard(
                radius: 18.0,
                padding: const EdgeInsets.all(QurafySpacing.space3 + 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (sources != null) ...[
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final (index, source) in sources.indexed)
                              Padding(
                                padding: EdgeInsets.only(
                                  right: index == sources.length - 1
                                      ? 0
                                      : QurafySpacing.space2,
                                ),
                                child: QfPill(
                                  label: source.name,
                                  isSelected: index == _selectedSource,
                                  dense: true,
                                  onTap: () =>
                                      setState(() => _selectedSource = index),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: QurafySpacing.space3),
                    ],
                    for (final (index, paragraph) in paragraphs.indexed)
                      Padding(
                        padding: EdgeInsets.only(
                          bottom: index == paragraphs.length - 1
                              ? 0
                              : QurafySpacing.space3,
                        ),
                        child: Text(
                          paragraph,
                          style: typography.body.copyWith(
                            fontSize: 13.5,
                            height: 1.65,
                            color: colors.body,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Nama pengirim di atas tiap balon.
class _BubbleLabel extends StatelessWidget {
  final String label;
  final bool isUser;

  const _BubbleLabel(this.label, {required this.isUser});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Text(
      label,
      style: typography.body.copyWith(
        fontSize: isUser ? 11.5 : 12.5,
        fontWeight: isUser ? FontWeight.w400 : FontWeight.w600,
        color: isUser ? colors.muted : colors.ink,
      ),
    );
  }
}

/// Avatar inisial untuk pengguna. Lebih personal daripada ikon orang generik
/// dan tidak perlu foto profil.
class _MonogramAvatar extends StatelessWidget {
  final String label;
  final double size;

  const _MonogramAvatar({required this.label, this.size = 24.0});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: colors.edgeSoft, shape: BoxShape.circle),
      child: Text(
        label,
        style: typography.label.copyWith(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: colors.muted,
        ),
      ),
    );
  }
}

/// Avatar Qurafy memakai logo aplikasi sampai aset maskot AI tersedia.
class _QurafyAvatar extends StatelessWidget {
  final double size;

  const _QurafyAvatar({this.size = 24.0});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colors.surface,
        shape: BoxShape.circle,
        border: Border.all(color: colors.edgeSoft, width: 1),
        boxShadow: qfCardShadow(context),
      ),
      child: ClipOval(
        child: Padding(
          padding: EdgeInsets.all(size * 0.06),
          child: Image.asset(
            'assets/logo.png',
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
            cacheWidth: (size * 3).round(),
          ),
        ),
      ),
    );
  }
}

class _ComingSoonNote extends StatelessWidget {
  const _ComingSoonNote();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: const EdgeInsets.only(top: QurafySpacing.space3),
      child: Text(
        'Tanya jawab langsung dengan Qurafy segera hadir',
        textAlign: TextAlign.center,
        style: typography.caption.copyWith(
          fontSize: 11.5,
          height: 1.5,
          color: colors.faint,
        ),
      ),
    );
  }
}

class _MissingVerse extends StatelessWidget {
  const _MissingVerse();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(QurafySpacing.space8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.messageCircle, size: 32, color: colors.faint),
            const SizedBox(height: QurafySpacing.space3),
            Text(
              'Pilih ayat dari daftar surah untuk membuka tafsirnya.',
              textAlign: TextAlign.center,
              style: typography.body.copyWith(
                fontSize: 14.0,
                height: 1.5,
                color: colors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
