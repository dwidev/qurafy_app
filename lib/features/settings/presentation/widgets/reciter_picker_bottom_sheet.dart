import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/localization/failure_copy.dart';
import 'package:qurafy_app/core/widgets/pickers/qf_reciter_preview_grid.dart';
import 'package:qurafy_app/features/quran/domain/entities/reciter.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/reciters/reciters_cubit.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/reciters/reciters_state.dart';

/// Lembar modal pemilih qari murottal dalam format grid 3 kolom beravatar bulat.
///
/// Pengguna dapat memutar cuplikan audio tiap qari atau memilih qari
/// favorit untuk bacaan murottal.
class ReciterPickerBottomSheet extends StatelessWidget {
  final int selectedReciterId;
  final ValueChanged<Reciter> onReciterSelected;

  const ReciterPickerBottomSheet({
    super.key,
    required this.selectedReciterId,
    required this.onReciterSelected,
  });

  /// Menampilkan bottom sheet pemilih qari dengan dependency injection BLoC.
  static Future<void> show({
    required BuildContext context,
    required int selectedReciterId,
    required ValueChanged<Reciter> onReciterSelected,
  }) {
    final colors = context.colors;
    return showModalBottomSheet(
      context: context,
      backgroundColor: colors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
      ),
      builder: (modalContext) => BlocProvider(
        create: (_) => getIt<RecitersCubit>()..loadReciters(),
        child: ReciterPickerBottomSheet(
          selectedReciterId: selectedReciterId,
          onReciterSelected: onReciterSelected,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return SafeArea(
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36.0,
                height: 4.0,
                decoration: BoxDecoration(
                  color: colors.edgeSoft,
                  borderRadius: BorderRadius.circular(2.0),
                ),
              ),
            ),
            const SizedBox(height: 16.0),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.settingsReciterPickerTitle,
                  style: typography.heading.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colors.ink,
                    fontSize: 18.0,
                  ),
                ),
                const SizedBox(height: 2.0),
                Text(
                  context.l10n.settingsReciterPickerSubtitle,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.0,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16.0),
            Expanded(
              child: BlocBuilder<RecitersCubit, RecitersState>(
                builder: (context, state) {
                  if (state is RecitersLoading) {
                    return Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(
                          colors.accent,
                        ),
                      ),
                    );
                  }

                  if (state is RecitersError) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            LucideIcons.alertCircle,
                            size: 36.0,
                            color: colors.muted,
                          ),
                          const SizedBox(height: 8.0),
                          Text(
                            localizedFailureMessage(
                              context,
                              code: state.code,
                              message: state.message,
                            ),
                            style: typography.body.copyWith(
                              color: colors.muted,
                              fontSize: 14.0,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12.0),
                          TextButton.icon(
                            onPressed: () {
                              context.read<RecitersCubit>().loadReciters();
                            },
                            icon: Icon(
                              LucideIcons.refreshCw,
                              size: 16.0,
                              color: colors.accent,
                            ),
                            label: Text(
                              context.l10n.commonRetry,
                              style: typography.caption.copyWith(
                                color: colors.accent,
                                fontWeight: FontWeight.bold,
                                fontSize: 12.0,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  if (state is RecitersLoaded) {
                    final reciters = state.reciters;

                    if (reciters.isEmpty) {
                      return Center(
                        child: Text(
                          context.l10n.settingsRecitersUnavailable,
                          style: typography.body.copyWith(
                            color: colors.muted,
                            fontSize: 14.0,
                          ),
                        ),
                      );
                    }

                    return QfReciterPreviewGrid(
                      reciters: reciters,
                      selectedReciterId: selectedReciterId,
                      onSelected: (reciter) {
                        onReciterSelected(reciter);
                        Navigator.of(context).pop();
                      },
                    );
                  }

                  return const SizedBox.shrink();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
