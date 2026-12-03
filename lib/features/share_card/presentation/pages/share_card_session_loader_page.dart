import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../domain/entities/share_card_session_reference.dart';
import '../bloc/share_card_session_cubit.dart';
import '../bloc/share_card_session_state.dart';
import 'share_card_session_page.dart';

/// Gerbang kartu bagikan: memuat ringkasan dari server berdasarkan id yang
/// dibawa pembaca, lalu menyerahkan isinya ke [ShareCardSessionPage].
///
/// Kalau pemuatan gagal, pengguna tetap bisa mencoba lagi tanpa keluar dari
/// layar — datanya hanya satu panggilan, bukan alur panjang.
class ShareCardSessionLoaderPage extends StatelessWidget {
  /// `null` bila URL tidak membawa id yang valid (mis. tautan lama).
  final ShareCardSessionReference? reference;

  const ShareCardSessionLoaderPage({super.key, required this.reference});

  @override
  Widget build(BuildContext context) {
    final ref = reference;
    if (ref == null) return const _ShareCardMissingView();

    return BlocProvider(
      create: (_) => getIt<ShareCardSessionCubit>()..load(ref, context.l10n),
      child: BlocBuilder<ShareCardSessionCubit, ShareCardSessionState>(
        builder: (context, state) => switch (state) {
          ShareCardSessionLoaded(:final data) => ShareCardSessionPage(
            data: data,
          ),
          ShareCardSessionFailed(:final message) => _ShareCardErrorView(
            message: message,
            onRetry: () =>
                context.read<ShareCardSessionCubit>().load(ref, context.l10n),
          ),
          ShareCardSessionLoading() => const _ShareCardLoadingView(),
        },
      ),
    );
  }
}

class _ShareCardMissingView extends StatelessWidget {
  const _ShareCardMissingView();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Scaffold(
      backgroundColor: colors.paper,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(QurafySpacing.space6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  context.l10n.shareCardMissingTitle,
                  textAlign: TextAlign.center,
                  style: typography.body.copyWith(
                    fontSize: 14.0,
                    height: 1.5,
                    color: colors.muted,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space4),
                QfButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  variant: QfButtonVariant.secondary,
                  label: context.l10n.shareCardBack,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ShareCardLoadingView extends StatelessWidget {
  const _ShareCardLoadingView();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.paper,
      body: const SafeArea(child: Center(child: CircularProgressIndicator())),
    );
  }
}

class _ShareCardErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ShareCardErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Scaffold(
      backgroundColor: colors.paper,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: Padding(
                padding: const EdgeInsets.all(QurafySpacing.space6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: typography.body.copyWith(
                        fontSize: 14.0,
                        height: 1.5,
                        color: colors.muted,
                      ),
                    ),
                    const SizedBox(height: QurafySpacing.space4),
                    QfButton(
                      onPressed: onRetry,
                      variant: QfButtonVariant.primary,
                      label: context.l10n.commonRetry,
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: QurafySpacing.space2,
              top: QurafySpacing.space2,
              child: IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: Icon(LucideIcons.x, color: colors.ink, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
