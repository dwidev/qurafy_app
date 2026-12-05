import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/localization/locale_cubit.dart';
import '../../../../core/reader/reading_session_start_time.dart';
import '../../../../core/reader/save_context.dart';
import '../../../../core/widgets/qf_loading_dialog.dart';
import '../../../../core/widgets/qf_snack_bar.dart';
import '../../../../core/widgets/reader/qf_verse_reader_shell.dart';
import '../../../../features/quran/domain/entities/position.dart';
import '../../../../features/quran/presentation/reader/verse_sources/schedule_verse_source.dart';
import '../../../focus_lock/presentation/bloc/focus_lock_bloc.dart';
import '../../../milestone/presentation/milestone_unlock_presenter.dart';
import '../../domain/entities/complete_schedule_result.dart';
import '../../../settings/domain/entities/user_settings.dart';
import '../../../settings/presentation/bloc/settings_bloc.dart';
import '../../../settings/presentation/bloc/settings_state.dart';
import '../bloc/today_schedule/today_schedule_bloc.dart';
import '../bloc/today_schedule/today_schedule_state.dart';
import '../reader/khatam_reader_policies.dart';
import '../widgets/save_session_dialog.dart';
import 'reading_session_controller.dart';

/// Thin host for an individual khatam reading session.
///
/// The actual reader UI lives in [QfVerseReaderShell]. This page only supplies the
/// feature-specific policies, the session controller, and the BLoC listener
/// that handles completion / loading / errors.
class KhatamReaderPage extends StatefulWidget {
  final String title;

  /// ID jadwal individual. `null` untuk sesi grup (deprecated path).
  final String? scheduleId;
  final Position startPosition;
  final Position? endPosition;
  final int initialSessionCount;
  final bool initialFocusMode;

  /// Judul plan, dipakui layar khatam selesai kalau sesi ini yang menuntaskannya.
  final String? planTitle;

  /// Apakah sesi ini berasal dari Khatam Bareng (grup).
  ///
  /// **Deprecated:** grup sekarang menggunakan [GroupReaderPage]. Field ini
  /// tetap dipertahankan agar router lama dan pemanggil eksternal tidak patah.
  final bool isGroupSession;

  /// ID grup — wajib diisi bila [isGroupSession] `true`.
  final String? groupId;

  /// ID slot relay grup — wajib diisi bila [isGroupSession] `true`.
  final String? slotId;

  const KhatamReaderPage({
    super.key,
    required this.title,
    this.scheduleId,
    this.initialSessionCount = 0,
    this.startPosition = const Position(
      page: 1,
      surah: 1,
      verse: 1,
      juz: 1,
      surahNameId: 'Al-Fatihah',
      surahNameArabic: 'الفاتحة',
    ),
    this.endPosition,
    this.initialFocusMode = false,
    this.planTitle,
    this.isGroupSession = false,
    this.groupId,
    this.slotId,
  });

  @override
  State<KhatamReaderPage> createState() => _KhatamReaderPageState();
}

class _KhatamReaderPageState extends State<KhatamReaderPage> {
  late final TodayScheduleBloc _todayScheduleBloc;
  late final ReadingSessionController _session;
  late final FocusLockBloc _focusLockBloc;

  late final KhatamReaderSavePolicy _savePolicy;
  late final KhatamReaderCompletionPolicy _completionPolicy;

  bool _isSubmitting = false;
  String? _selectedFeelingEmoji;

  /// Jam dinding saat halaman ini hidup — batas bawah jam mulai sesi, supaya
  /// jam perangkat yang mundur tak menggeser sesi ke hari yang salah
  /// (`docs/api-contract.md` §3.20.20).
  late final DateTime _openedAt;

  @override
  void initState() {
    super.initState();
    _openedAt = DateTime.now();
    _focusLockBloc = context.read<FocusLockBloc>();
    _todayScheduleBloc = getIt<TodayScheduleBloc>();

    _session = ReadingSessionController(
      scheduleId: widget.scheduleId,
      initialSessionCount: widget.initialSessionCount,
      startPosition: widget.startPosition,
    );

    _savePolicy = KhatamReaderSavePolicy(
      _todayScheduleBloc,
      widget.scheduleId ?? '',
      language: context.read<LocaleCubit>().state.code,
    );
    _completionPolicy = KhatamReaderCompletionPolicy(
      bloc: _todayScheduleBloc,
      planTitle: widget.planTitle,
      scheduleId: widget.scheduleId ?? '',
      onFeelingSelected: (emoji) => _selectedFeelingEmoji = emoji,
      onSubmittingStarted: () => setState(() => _isSubmitting = true),
    );
  }

  Future<void> _onBack(BuildContext context) async {
    if (!_session.isEligibleToSave) {
      if (context.mounted) context.pop();
      return;
    }

    final currentSurahName = _session.currentPosition.surahNameId;

    final confirmed = await SaveSessionDialog.show(
      context,
      session: _session,
      currentSurahName: currentSurahName,
    );

    if (confirmed && context.mounted) {
      QfLoadingDialog.show(context);

      // Tunggu response save sebelum keluar: sukses → pop, gagal → tetap di
      // reader dengan pesan error.
      final timeoutMessage = context.l10n.khatamSaveTimeout;
      final resultFuture = _todayScheduleBloc.stream
          .firstWhere(
            (state) =>
                state is TodayScheduleSessionSaved ||
                state is TodayScheduleSessionSaveError,
          )
          .timeout(
            const Duration(seconds: 20),
            onTimeout: () => TodayScheduleSessionSaveError(timeoutMessage),
          );

      await _savePolicy.save(
        ReadingSessionStartTime.build(
          now: DateTime.now(),
          secondsElapsed: _session.secondsElapsed,
          earliestPossible: _openedAt,
          assemble: (startedAt, endedAt) => SaveContext(
            start: _session.startPosition,
            end: _session.currentPosition,
            startedAt: startedAt,
            endedAt: endedAt,
            durationSeconds: _session.secondsElapsed,
          ),
        ),
      );

      final result = await resultFuture;
      if (!context.mounted) return;
      QfLoadingDialog.hide(context);

      if (result is TodayScheduleSessionSaveError) {
        QfSnackBar.error(context, result.message);
        return;
      }

      _session.saveSilently(force: true);
      if (result is TodayScheduleSessionSaved) {
        await MilestoneUnlockPresenter.present(
          context,
          result.session.milestone,
        );
      }
      if (!context.mounted) return;
      context.pop();
    }
  }

  void _onCompleteSuccess(BuildContext context, CompleteScheduleResult result) {
    if (_isSubmitting) {
      _isSubmitting = false;
      QfLoadingDialog.hide(context);
      if (context.mounted) {
        _completionPolicy.finishSession(
          context,
          result,
          selectedFeelingEmoji: _selectedFeelingEmoji,
        );
      }
    }
  }

  void _onError(BuildContext context, String message) {
    if (_isSubmitting) {
      _isSubmitting = false;
      QfLoadingDialog.hide(context);
      QfSnackBar.error(context, message);
    }
  }

  @override
  void dispose() {
    _session.dispose();
    _todayScheduleBloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settingsState = context.read<SettingsBloc>().state;
    final recitationId = settingsState is SettingsLoaded
        ? settingsState.settings.recitationId
        : const UserSettings().recitationId;

    return BlocProvider.value(
      value: _todayScheduleBloc,
      child: BlocListener<TodayScheduleBloc, TodayScheduleState>(
        listener: (context, state) {
          if (state is TodayScheduleLoading) {
            if (_isSubmitting) {
              QfLoadingDialog.show(context);
            }
          } else if (state is TodayScheduleCompleteSuccess) {
            _onCompleteSuccess(context, state.result);
          } else if (state is TodayScheduleError) {
            _onError(context, state.message);
          }
        },
        child: QfVerseReaderShell.create(
          verseSource: ScheduleVerseSource(
            widget.scheduleId ?? '',
            widget.title,
            recitationId: recitationId,
          ),
          title: widget.title,
          startPosition: widget.startPosition,
          // Sesi personal dianggap lanjutan bila sudah ada sesi sebelumnya —
          // `startPosition` sudah diarahkan ke `resumePosition` oleh router.
          isResuming: widget.initialSessionCount > 0,
          endPosition: widget.endPosition,
          initialFocusMode: widget.initialFocusMode,
          session: _session,
          savePolicy: _savePolicy,
          completionPolicy: _completionPolicy,
          focusLockBloc: _focusLockBloc,
          onBack: () => _onBack(context),
          enableAudio: true,
          singleVerseAudio: true,
        ),
      ),
    );
  }
}
