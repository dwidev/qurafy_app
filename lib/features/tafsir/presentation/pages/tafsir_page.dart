import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/localization/failure_copy.dart';
import '../../../../core/router/params/tafsir_route_params.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../bloc/tafsir_bloc.dart';
import '../bloc/tafsir_event.dart';
import '../bloc/tafsir_state.dart';
import '../widgets/tafsir_answer_card.dart';
import '../widgets/tafsir_answer_skeleton.dart';
import '../widgets/tafsir_verse_card.dart';

/// Ruang tafsir satu ayat.
///
/// Ayat duduk di kartu konteks di puncak, lalu tafsir dari API mengalir di
/// bawahnya. Sumber yang tersedia dimuat sekali; berpindah sumber hanya
/// mengganti isi kartu, bukan memanggil ulang API.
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

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        centerTitle: true,
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, size: 20, color: colors.ink),
          onPressed: () => context.pop(),
        ),
        titleSpacing: 0,
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              context.l10n.tafsirTitle,
              style: typography.heading.copyWith(
                fontSize: 18.0,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
                color: colors.ink,
              ),
            ),
            if (data != null)
              Text(
                context.l10n.tafsirHeaderSubtitle(
                  data.displaySurahName,
                  data.ayah,
                ),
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
          : BlocProvider(
              create: (_) => getIt<TafsirBloc>(),
              child: _TafsirBody(params: data),
            ),
    );
  }
}

class _TafsirBody extends StatefulWidget {
  final TafsirRouteParams params;

  const _TafsirBody({required this.params});

  @override
  State<_TafsirBody> createState() => _TafsirBodyState();
}

class _TafsirBodyState extends State<_TafsirBody> {
  String get _verseKey => '${widget.params.surah}:${widget.params.ayah}';

  @override
  void initState() {
    super.initState();
    // Request ditembak setelah halaman tampil, supaya skeleton terlihat utuh
    // alih-alih tertutup animasi transisi rute.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<TafsirBloc>().add(LoadTafsirEvent(_verseKey));
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space4,
        QurafySpacing.space2,
        QurafySpacing.space4,
        QurafySpacing.space8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TafsirVerseCard(
            params: widget.params,
            question: context.l10n.tafsirDefaultQuestion,
          ),
          const SizedBox(height: QurafySpacing.space6),
          BlocBuilder<TafsirBloc, TafsirState>(
            builder: (context, state) {
              return switch (state) {
                TafsirLoaded() => TafsirAnswerCard(
                  sources: state.sources,
                  selectedIndex: state.selectedIndex,
                  onSelect: (index) => context.read<TafsirBloc>().add(
                    SelectTafsirSourceEvent(index),
                  ),
                ),
                TafsirError() => _TafsirErrorCard(
                  message: state.isUnavailable
                      ? context.l10n.tafsirUnavailable
                      : localizedFailureMessage(
                          context,
                          code: state.code,
                          message: state.message,
                        ),
                  onRetry: () => context.read<TafsirBloc>().add(
                    LoadTafsirEvent(_verseKey),
                  ),
                ),
                TafsirInitial() ||
                TafsirLoading() => const TafsirAnswerSkeleton(),
              };
            },
          ),
        ],
      ),
    );
  }
}

class _TafsirErrorCard extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _TafsirErrorCard({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return QfSurfaceCard(
      radius: 18.0,
      padding: const EdgeInsets.all(QurafySpacing.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.tafsirLoadErrorTitle,
            style: typography.body.copyWith(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: colors.ink,
            ),
          ),
          const SizedBox(height: QurafySpacing.space2),
          Text(
            message,
            style: typography.body.copyWith(
              fontSize: 12.5,
              height: 1.5,
              color: colors.muted,
            ),
          ),
          const SizedBox(height: QurafySpacing.space3),
          QfButton(
            label: context.l10n.commonRetry,
            variant: QfButtonVariant.secondary,
            size: QfButtonSize.sm,
            onPressed: onRetry,
          ),
        ],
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
              context.l10n.tafsirMissingVerseMessage,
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
