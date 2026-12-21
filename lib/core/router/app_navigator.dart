import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_bloc.dart';

import '../data/quran_data.dart';
import '../extensions/context_extension.dart';
import '../../features/khatam/domain/entities/khatam_schedule.dart';
import '../../features/share_card/domain/entities/share_card_session_reference.dart';
import '../../features/read/presentation/widgets/focus_mode_sheet.dart';
import '../../features/settings/domain/entities/user_settings.dart';
import '../../features/settings/presentation/bloc/settings_bloc.dart';
import '../../features/settings/presentation/bloc/settings_state.dart';
import 'app_router.dart';

/// Helper navigasi tingkat aplikasi yang membangun URL & membuka sheet.
///
/// Dipisah dari [AppRouter] supaya berkas router hanya berisi **path + definisi
/// `router`**, sementara penyusunan query panjang dan alur "mulai membaca"
/// (focus-mode sheet → reader/timer) tinggal di sini.
///
/// Semua method statis; tidak ada instance.
class AppNavigator {
  AppNavigator._();

  /// Membuka layar baca untuk [schedule] — mode fisik ([PhysicalTimerPage])
  /// atau mode app ([KhatamReaderPage]) — dengan posisi resume bila ada.
  static Future<Object?> navigateToReading({
    required BuildContext context,
    required KhatamSchedule schedule,
    required bool isPhysical,
    required bool isFocusMode,
    String? planTitle,
    int? totalDays,
  }) {
    final resumePos = schedule.resumePosition;
    final resumeTitle = schedule.formattedResumeVerseRange;

    if (isPhysical) {
      final startSurah = resumePos.surah != 0
          ? resumePos.surah
          : (schedule.startPosition.surah != 0
                ? schedule.startPosition.surah
                : 1);
      final startVerse = resumePos.verse != 0
          ? resumePos.verse
          : (schedule.startPosition.verse != 0
                ? schedule.startPosition.verse
                : 1);
      final endSurah = schedule.endPosition.surah != 0
          ? schedule.endPosition.surah
          : startSurah;
      final endVerse = schedule.endPosition.verse != 0
          ? schedule.endPosition.verse
          : startVerse;
      final endPage = schedule.endPosition.page != 0
          ? schedule.endPosition.page
          : 1;
      // Halaman/juz awal wajib ikut dikirim: `startPosition.page`/`juz` = 0
      // ditolak backend pada POST reading-session.
      final startPage = resumePos.page != 0
          ? resumePos.page
          : (schedule.startPosition.page != 0
                ? schedule.startPosition.page
                : endPage);
      final juz = resumePos.juz != 0
          ? resumePos.juz
          : (schedule.startPosition.juz != 0
                ? schedule.startPosition.juz
                : (schedule.endPosition.juz != 0
                      ? schedule.endPosition.juz
                      : 1));
      final dayNumber = schedule.dayNumber;
      final tDays = totalDays ?? 30;
      final pTitle = planTitle ?? context.l10n.khatamDefaultPlanTitle;
      final scheduleQuery =
          '&scheduleId=${schedule.id}'
          '&startSurah=$startSurah'
          '&startVerse=$startVerse'
          '&startPage=$startPage'
          '&endSurah=$endSurah'
          '&endVerse=$endVerse'
          '&endPage=$endPage'
          '&juz=$juz'
          '&dayNumber=$dayNumber'
          '&totalDays=$tDays'
          '&planTitle=${Uri.encodeComponent(pTitle)}'
          '&targetTitle=${Uri.encodeComponent(resumeTitle)}';
      return context.push<Object?>(
        '${AppRouter.physicalTimerPath}?focus=$isFocusMode$scheduleQuery',
      );
    } else {
      final startSurah = resumePos.surah != 0
          ? resumePos.surah
          : (schedule.startPosition.surah != 0
                ? schedule.startPosition.surah
                : 1);
      final startVerse = resumePos.verse != 0
          ? resumePos.verse
          : (schedule.startPosition.verse != 0
                ? schedule.startPosition.verse
                : 1);
      final startPage = resumePos.page != 0
          ? resumePos.page
          : (schedule.startPosition.page != 0
                ? schedule.startPosition.page
                : 1);
      final endSurah = schedule.endPosition.surah != 0
          ? schedule.endPosition.surah
          : startSurah;
      final endVerse = schedule.endPosition.verse != 0
          ? schedule.endPosition.verse
          : startVerse;
      final endPage = schedule.endPosition.page != 0
          ? schedule.endPosition.page
          : startPage;
      final pTitle = planTitle ?? context.l10n.khatamDefaultPlanTitle;

      final settingsState = context.read<SettingsBloc>().state;
      final mode = settingsState is SettingsLoaded
          ? settingsState.settings.readerMode
          : const UserSettings().readerMode;

      if (mode == 'mushaf') {
        final mushafPage = startPage != 0
            ? startPage
            : (startSurah >= 1 && startSurah <= 114
                  ? getSurahStartPage(startSurah)
                  : 1);
        final juz = resumePos.juz != 0
            ? resumePos.juz
            : (schedule.startPosition.juz != 0
                  ? schedule.startPosition.juz
                  : (schedule.endPosition.juz != 0
                        ? schedule.endPosition.juz
                        : 1));
        final endJuz = schedule.endPosition.juz != 0
            ? schedule.endPosition.juz
            : juz;
        final mushafQuery =
            'page=$mushafPage'
            '&scheduleId=${schedule.id}'
            '&juz=$juz'
            '&endJuz=$endJuz'
            '&planTitle=${Uri.encodeComponent(pTitle)}'
            '&targetTitle=${Uri.encodeComponent(resumeTitle)}'
            '&startSurah=$startSurah'
            '&startVerse=$startVerse'
            '&startPage=$startPage'
            '&endSurah=$endSurah'
            '&endVerse=$endVerse'
            '&endPage=$endPage';
        return context.push<Object?>(
          '${AppRouter.khatamMushafPath}?$mushafQuery',
        );
      }

      final scheduleQuery =
          '&scheduleId=${schedule.id}'
          '&startSurah=$startSurah'
          '&startVerse=$startVerse'
          '&startPage=$startPage'
          '&endSurah=$endSurah'
          '&endVerse=$endVerse'
          '&endPage=$endPage'
          '&title=${Uri.encodeComponent(schedule.formattedVerseRange)}'
          '&sessionCount=${schedule.sessionCount}'
          '&planTitle=${Uri.encodeComponent(pTitle)}';
      return context.push<Object?>(
        '${AppRouter.khatamReaderPath}?focus=$isFocusMode$scheduleQuery',
      );
    }
  }

  /// URL pembaca Khatam Bareng (grup) — memakai rute [AppRouter.khatamReaderPath]
  /// yang sama dengan pembaca individual, tetapi mengirimkan bendera
  /// `isGroup=true` beserta `groupId`/`slotId` agar halaman tahu bahwa
  /// penyimpanan sesi harus ditujukan ke endpoint grup, bukan endpoint jadwal
  /// individual.
  ///
  /// `resumeSurah`/`resumeVerse`/`resumePage`/`resumeJuz` mengirim **posisi
  /// lanjutan sesi** pemanggil (`RelaySlot.resumeFrom`, §3.20.0). Bila ada,
  /// posisi awal pembaca memakai resume alih-alih awal porsi, sehingga shell
  /// auto-scroll ke ayat berikutnya yang belum dibaca. Rentang ayat tetap
  /// dimuat dari server lewat `groupId`+`slotId`, jadi resume tidak mengubah
  /// cakupan porsi.
  ///
  /// Pemanggil cukup `context.push(AppNavigator.groupReaderUrl(...))`.
  static String groupReaderUrl({
    required String groupId,
    required String slotId,
    required String title,
    required int startSurah,
    required int startVerse,
    required int endSurah,
    required int endVerse,
    bool focusMode = false,
    int? resumeSurah,
    int? resumeVerse,
    int? resumePage,
    int? resumeJuz,
    int? startPage,
  }) {
    final effectiveStartSurah = resumeSurah ?? startSurah;
    final effectiveStartVerse = resumeVerse ?? startVerse;
    final resumeQuery = resumeSurah != null && resumeVerse != null
        ? '&resumeSurah=$resumeSurah'
              '&resumeVerse=$resumeVerse'
              '&resumePage=${resumePage ?? startPage ?? 1}'
              '${resumeJuz != null ? '&resumeJuz=$resumeJuz' : ''}'
        : '';
    return '${AppRouter.khatamReaderPath}'
        '?isGroup=true'
        '&groupId=$groupId'
        '&slotId=$slotId'
        '&title=${Uri.encodeComponent(title)}'
        '&startSurah=$effectiveStartSurah'
        '&startVerse=$effectiveStartVerse'
        '&startPage=${resumePage ?? startPage ?? 1}'
        '&endSurah=$endSurah'
        '&endVerse=$endVerse'
        '&focus=$focusMode'
        '$resumeQuery';
  }

  /// URL pembaca mushaf Khatam Bareng — padanan [groupReaderUrl] untuk
  /// preferensi [UserSettings.readerMode] `'mushaf'`.
  ///
  /// Memakai rute [AppRouter.khatamMushafPath] dengan `isGroup=true` supaya
  /// halaman menyimpan sesi ke endpoint grup (`POST /groups/{groupId}/sessions`,
  /// §3.20.20), bukan endpoint jadwal personal.
  ///
  /// Halaman awal dan posisi mulai mengikuti [resumeSurah]/[resumeVerse] bila
  /// porsi sudah punya sesi (`RelaySlot.resumeFrom`, §3.20.0); [startPage]/
  /// [endPage] tetap menjadi batas porsi sehingga pembaca tidak bisa keluar
  /// dari giliran.
  static String groupMushafUrl({
    required String groupId,
    required String slotId,
    required String title,
    required int startSurah,
    required int startVerse,
    required int endSurah,
    required int endVerse,
    String? groupTitle,
    int? startPage,
    int? endPage,
    int? resumeSurah,
    int? resumeVerse,
    int? resumePage,
    int? juz,
    int? endJuz,
  }) {
    final porsiStart = startPage ?? 1;
    final end = endPage ?? porsiStart;
    final hasResume = resumeSurah != null && resumeVerse != null;
    // Posisi buka: lanjutan sesi bila ada, kalau tidak awal porsi.
    final page = (resumePage ?? porsiStart).clamp(porsiStart, end);
    final effectiveStartSurah = hasResume ? resumeSurah : startSurah;
    final effectiveStartVerse = hasResume ? resumeVerse : startVerse;
    final effectiveStartPage = hasResume ? page : porsiStart;
    final startJuz = juz ?? 1;
    final lastJuz = endJuz ?? startJuz;

    return '${AppRouter.khatamMushafPath}'
        '?isGroup=true'
        '&groupId=$groupId'
        '&slotId=$slotId'
        '&page=$page'
        '&juz=$startJuz'
        '&endJuz=$lastJuz'
        '&planTitle=${Uri.encodeComponent(groupTitle ?? 'Khatam Bareng')}'
        '&targetTitle=${Uri.encodeComponent(title)}'
        '&startSurah=$effectiveStartSurah'
        '&startVerse=$effectiveStartVerse'
        '&startPage=$effectiveStartPage'
        '&endSurah=$endSurah'
        '&endVerse=$endVerse'
        '&endPage=$end';
  }

  /// Membuka [FocusModeSheet] untuk porsi baca grup (Khatam Bareng).
  ///
  /// Mirip dengan [openFocusModeSheet] untuk jadwal personal, tetapi tidak
  /// menampilkan label "HARI KE-" (tidak relevan untuk grup) dan mengarahkan
  /// user ke pembaca sesuai [UserSettings.readerMode]: mushaf
  /// ([groupMushafUrl]) atau per-ayat ([groupReaderUrl]). Mode fisik selalu ke
  /// `GroupPhysicalTimerPage`.
  static void openGroupFocusModeSheet({
    required BuildContext context,
    required String groupId,
    required String slotId,
    required String title,
    required int startSurah,
    required int startVerse,
    required int endSurah,
    required int endVerse,
    String? groupTitle,
    int? endPage,
    int? startPage,
    int? startJuz,
    int? endJuz,
    int? resumeSurah,
    int? resumeVerse,
    int? resumePage,
    int? resumeJuz,
  }) {
    final hasResume = resumeSurah != null && resumeVerse != null;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => FocusModeSheet(
        dayNumber: null,
        targetTitle: title,
        estimatedReading: null,
        isResume: hasResume,
        onStart: (isPhysical, isFocusMode) {
          if (isPhysical) {
            context.push(
              groupPhysicalTimerUrl(
                groupId: groupId,
                slotId: slotId,
                title: title,
                startSurah: startSurah,
                startVerse: startVerse,
                endSurah: endSurah,
                endVerse: endVerse,
                startPage: startPage,
                endPage: endPage,
                startJuz: startJuz,
                resumeSurah: resumeSurah,
                resumeVerse: resumeVerse,
                resumePage: resumePage,
                resumeJuz: resumeJuz,
                focusMode: isFocusMode,
              ),
            );
          } else {
            final settingsState = context.read<SettingsBloc>().state;
            final mode = settingsState is SettingsLoaded
                ? settingsState.settings.readerMode
                : const UserSettings().readerMode;

            if (mode == 'mushaf' || mode == 'page') {
              context.push(
                groupMushafUrl(
                  groupId: groupId,
                  slotId: slotId,
                  title: title,
                  groupTitle: groupTitle,
                  startSurah: startSurah,
                  startVerse: startVerse,
                  endSurah: endSurah,
                  endVerse: endVerse,
                  startPage: startPage,
                  endPage: endPage,
                  resumeSurah: resumeSurah,
                  resumeVerse: resumeVerse,
                  resumePage: resumePage,
                  juz: resumeJuz ?? startJuz,
                  endJuz: endJuz ?? resumeJuz ?? startJuz,
                ),
              );
              return;
            }

            context.push(
              groupReaderUrl(
                groupId: groupId,
                slotId: slotId,
                title: title,
                startSurah: startSurah,
                startVerse: startVerse,
                endSurah: endSurah,
                endVerse: endVerse,
                startPage: startPage,
                resumeSurah: resumeSurah,
                resumeVerse: resumeVerse,
                resumePage: resumePage,
                resumeJuz: resumeJuz,
                focusMode: isFocusMode,
              ),
            );
          }
        },
      ),
    );
  }

  /// URL timer fisik Khatam Bareng — padanan [groupReaderUrl] untuk mode
  /// `Al-Quran Fisik`.
  ///
  /// Bila porsi sudah punya sesi, mulai timer di `resumeFrom` supaya sesi yang
  /// disimpan meneruskan bacaan (server menolak `start` yang mundur dari akhir
  /// sesi sebelumnya), bukan mengulang dari awal porsi.
  static String groupPhysicalTimerUrl({
    required String groupId,
    required String slotId,
    required String title,
    required int startSurah,
    required int startVerse,
    required int endSurah,
    required int endVerse,
    required bool focusMode,
    int? startPage,
    int? endPage,
    int? startJuz,
    int? resumeSurah,
    int? resumeVerse,
    int? resumePage,
    int? resumeJuz,
  }) {
    // `PhysicalTimerParams` mensyaratkan `start <= end`. Resume yang sudah
    // melewati ujung porsi (mis. sesi terakhir tepat di ayat terakhir) tidak
    // bisa dipakai sebagai awal timer, jadi jatuh kembali ke awal porsi.
    final hasResume =
        resumeSurah != null &&
        resumeVerse != null &&
        (resumeSurah < endSurah ||
            (resumeSurah == endSurah && resumeVerse <= endVerse));
    final effectiveStartSurah = hasResume ? resumeSurah : startSurah;
    final effectiveStartVerse = hasResume ? resumeVerse : startVerse;
    final effectiveStartPage = hasResume
        ? (resumePage ?? startPage ?? endPage ?? 1)
        : (startPage ?? endPage ?? 1);
    final juz = (hasResume ? resumeJuz : null) ?? startJuz ?? 1;

    return '${AppRouter.physicalTimerPath}?focus=$focusMode'
        '&isGroup=true'
        '&groupId=$groupId'
        '&slotId=$slotId'
        '&scheduleId=$slotId'
        '&startSurah=$effectiveStartSurah'
        '&startVerse=$effectiveStartVerse'
        '&startPage=$effectiveStartPage'
        '&endSurah=$endSurah'
        '&endVerse=$endVerse'
        '&endPage=${endPage ?? effectiveStartPage}'
        '&juz=$juz'
        // Porsi grup (relay) tidak punya konsep hari. Nilai wajib diisi agar
        // `PhysicalTimerParams.tryParse` lolos, tetapi dipakai `1/1` supaya
        // shell tahu ini bukan plan berhari-hari dan menyembunyikan metrik HARI.
        '&dayNumber=1'
        '&totalDays=1'
        '&planTitle=${Uri.encodeComponent(title)}'
        '&targetTitle=${Uri.encodeComponent(title)}';
  }

  /// Membuka halaman kartu bagikan untuk satu jadwal/porsi.
  ///
  /// Id dikirim sebagai query, bukan `extra`, supaya rute tetap bisa dibuka
  /// ulang tanpa kehilangan konteks dan halaman kartu memuat datanya sendiri.
  static void openShareCardSession(
    BuildContext context,
    ShareCardSessionReference reference,
  ) {
    final query = switch (reference) {
      ShareCardScheduleReference(:final scheduleId) =>
        '?scheduleId=${Uri.encodeComponent(scheduleId)}',
      ShareCardRelayReference(:final groupId, :final slotId) =>
        '?groupId=${Uri.encodeComponent(groupId)}'
            '&slotId=${Uri.encodeComponent(slotId)}',
    };
    context.push('${AppRouter.shareCardSessionPath}$query');
  }

  /// Membuka layar khatam selesai.
  ///
  /// Angkanya dikirim sebagai query, sama seperti rute lain, dan bukan lewat
  /// `extra`: `extra` hilang begitu rute disusun ulang dari URL, sedangkan
  /// halaman ini harus tetap bisa dibuka kembali dengan angkanya utuh.
  ///
  /// [replace] dipakai saat layar ini menggantikan sesi baca yang baru selesai —
  /// user tidak perlu kembali ke sesi yang sudah tuntas.
  static Future<void> openKhatamCompletion({
    required BuildContext context,
    required int daysDone,
    required int totalDays,
    required int percentCompleted,
    required int streakDays,
    DateTime? completedAt,
    String? planTitle,
    bool replace = false,
  }) {
    final completed = (completedAt ?? DateTime.now()).toIso8601String();
    final query =
        '?daysDone=$daysDone'
        '&totalDays=$totalDays'
        '&percent=$percentCompleted'
        '&streak=$streakDays'
        '&completedAt=${Uri.encodeComponent(completed)}'
        '${planTitle == null ? '' : '&planTitle=${Uri.encodeComponent(planTitle)}'}';

    final location = '${AppRouter.khatamCompletionPath}$query';

    // `pushReplacement` di go_router 14 mengembalikan `void`, jadi yang bisa
    // ditunggu hanya jalur `push`. Pemanggil yang menggantikan sesi baca tidak
    // menunggu apa pun dari layar ini.
    if (replace) {
      context.pushReplacement(location);
      return Future<void>.value();
    }

    return context.push<void>(location);
  }

  /// Membuka [FocusModeSheet] untuk jadwal personal.
  static void openFocusModeSheet({
    required BuildContext context,
    required KhatamSchedule schedule,
    String? planTitle,
    int? totalDays,
    void Function(Object? result)? onFinished,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => FocusModeSheet(
        dayNumber: schedule.dayNumber,
        targetTitle: schedule.formattedResumeVerseRange,
        estimatedReading: schedule.estimatedReading,
        isResume: schedule.hasSessions,
        onStart: (isPhysical, isFocusMode) {
          navigateToReading(
            context: context,
            schedule: schedule,
            isPhysical: isPhysical,
            isFocusMode: isFocusMode,
            planTitle: planTitle,
            totalDays: totalDays,
          ).then((result) {
            onFinished?.call(result);
          });
        },
      ),
    );
  }

  /// Membuka halaman buat plan.
  ///
  /// Selalu dipanggil dari layar di bawah shell (dashboard, halaman plan) yang
  /// menyediakan [KhatamPlanBloc], jadi bloc itu dipakai bersama lewat `extra`
  /// tanpa kepemilikan berpindah.
  ///
  /// [initialName] & [durationDays] dipakai saat pengguna memilih **template**
  /// di layar kosong: nama saran mengisi field nama, durasi mengisi tanggal
  /// target (dan pill durasi). Titik awal tetap Juz 1 — template membedakan
  /// hanya tempo, bukan titik mulai.
  ///
  /// [ramadanFlow] membuka halaman dengan konteks Ramadan aktif, menyetel
  /// tanggal mulai ke jendela Ramadan yang disarankan dan durasi awal 30 hari
  /// sementara status Ramadan tetap mengikuti tanggal yang dipilih pengguna.
  static Future<T?> openCreatePlan<T>({
    required BuildContext context,
    String? initialName,
    int? durationDays,
    bool ramadanFlow = false,
  }) {
    final bloc = context.read<KhatamPlanBloc>();

    final queryParams = <String, String>{
      'initialName': ?initialName,
      'durationDays': ?durationDays?.toString(),
      if (ramadanFlow) 'ramadan': '1',
    };
    final query = queryParams.isEmpty
        ? ''
        : '?${Uri(queryParameters: queryParams).query}';

    return context.push<T>('${AppRouter.createPlanPath}$query', extra: bloc);
  }

  /// Membuka pembaca Al-Qur'an berdasarkan preferensi [UserSettings.readerMode]:
  /// jika `'mushaf'` diarahkan ke [AppRouter.quranMushafPath], jika non-mushaf
  /// diarahkan ke [AppRouter.quranReaderPath].
  static void openQuranReader(
    BuildContext context, {
    required String surahName,
    required int chapter,
    int initialVerse = 1,
    int? page,
  }) {
    final settingsState = context.read<SettingsBloc>().state;
    final mode = settingsState is SettingsLoaded
        ? settingsState.settings.readerMode
        : const UserSettings().readerMode;

    if (mode == 'mushaf') {
      final targetPage =
          page ??
          (chapter >= 1 && chapter <= 114 ? getSurahStartPage(chapter) : 1);
      context.push('${AppRouter.quranMushafPath}?page=$targetPage');
    } else {
      context.push(
        '${AppRouter.quranReaderPath}?surahName=${Uri.encodeComponent(surahName)}&chapter=$chapter&initialVerse=$initialVerse',
      );
    }
  }
}
