// Fake platform ditulis sendiri untuk test ini. Paket interface-nya sudah ada
// lewat video_player (transitive), jadi tidak ada dependency baru.
// ignore_for_file: depend_on_referenced_packages

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_trophy.dart';
import 'package:qurafy_app/features/milestone/presentation/widgets/trophy_badge.dart';
import 'package:qurafy_app/features/milestone/presentation/widgets/trophy_reveal_dialog.dart';
import 'package:qurafy_app/features/onboarding/presentation/cubit/onboarding_intro_cubit.dart';
import 'package:qurafy_app/features/onboarding/presentation/pages/onboarding_intro_page.dart';
import 'package:qurafy_app/features/onboarding/domain/entities/onboarding_permission_status.dart';
import 'package:qurafy_app/features/onboarding/domain/repositories/onboarding_permission_repository.dart';
import 'package:qurafy_app/features/onboarding/presentation/cubit/onboarding_permission_cubit.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:video_player/video_player.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

const String _logoAsset = 'assets/videos/onboarding_logo_intro.mp4';
const String _mainAsset = 'assets/videos/onboarding_intro.mp4';

/// Cubit tanpa platform: state cukup di memori.
class _FakeIntroCubit extends Cubit<bool> implements OnboardingIntroCubit {
  _FakeIntroCubit() : super(false);

  @override
  Future<void> complete() async => emit(true);
}

typedef _Call = ({String op, int id, Duration? at});

/// Mencatat setiap perintah platform per player, dan bisa mengirim event
/// `initialized` / `completed` seperti decoder sungguhan.
class _FakeVideoPlayerPlatform extends VideoPlayerPlatform {
  final Map<int, StreamController<VideoEvent>> _events = {};
  final Map<int, String> _assets = {};
  final Map<int, Duration> _positions = {};
  final List<_Call> calls = [];

  /// Dipanggil tepat saat `play` dikirim ke platform.
  void Function(int playerId)? onPlay;

  /// Kalau diisi, event `initialized` ditahan sampai completer selesai —
  /// dipakai untuk memeriksa layar selama video utama masih disiapkan.
  Completer<void>? initGate;

  int _nextId = 1;

  int idForAsset(String asset) =>
      _assets.entries.firstWhere((entry) => entry.value == asset).key;

  Iterable<String> get createdAssets => _assets.values;

  int playCount(int playerId) =>
      calls.where((c) => c.op == 'play' && c.id == playerId).length;

  int indexOf(String op, int playerId, [Duration? at]) => calls.indexWhere(
    (c) => c.op == op && c.id == playerId && (at == null || c.at == at),
  );

  String lastOpFor(int playerId) =>
      calls.where((c) => c.id == playerId).last.op;

  void complete(int playerId) =>
      _events[playerId]!.add(VideoEvent(eventType: VideoEventType.completed));

  @override
  Future<void> init() async {}

  @override
  Future<void> dispose(int playerId) async {}

  @override
  Future<int?> createWithOptions(VideoCreationOptions options) async {
    final asset = options.dataSource.asset ?? '';
    final id = _nextId++;
    _assets[id] = asset;
    _positions[id] = Duration.zero;
    _events[id] = StreamController<VideoEvent>();
    calls.add((op: 'create', id: id, at: null));
    return id;
  }

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) {
    final events = _events[playerId]!;
    // Setelah listener terpasang (dipanggil di turn yang sama).
    scheduleMicrotask(() async {
      if (initGate != null) await initGate!.future;
      if (events.isClosed) return;
      events.add(
        VideoEvent(
          eventType: VideoEventType.initialized,
          duration: const Duration(seconds: 2),
          size: const Size(96, 96),
        ),
      );
    });
    return events.stream;
  }

  @override
  Future<void> setLooping(int playerId, bool looping) async {}

  @override
  Future<void> play(int playerId) async {
    calls.add((op: 'play', id: playerId, at: null));
    onPlay?.call(playerId);
  }

  @override
  Future<void> pause(int playerId) async {
    calls.add((op: 'pause', id: playerId, at: null));
  }

  @override
  Future<void> seekTo(int playerId, Duration position) async {
    calls.add((op: 'seek', id: playerId, at: position));
    _positions[playerId] = position;
  }

  @override
  Future<void> setVolume(int playerId, double volume) async {}

  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async {}

  @override
  Future<void> setPreventsDisplaySleepDuringVideoPlayback(
    int playerId,
    bool preventsDisplaySleepDuringVideoPlayback,
  ) async {}

  @override
  Future<Duration> getPosition(int playerId) async =>
      _positions[playerId] ?? Duration.zero;

  @override
  Widget buildViewWithOptions(VideoViewOptions options) =>
      const SizedBox.shrink();
}

class _FakePermissionRepository implements OnboardingPermissionRepository {
  @override
  Future<OnboardingPermissionStatus> checkLocationStatus() async =>
      OnboardingPermissionStatus.granted;

  @override
  Future<OnboardingPermissionStatus> checkNotificationStatus() async =>
      OnboardingPermissionStatus.granted;

  @override
  Future<OnboardingPermissionStatus> requestLocation() async =>
      OnboardingPermissionStatus.granted;

  @override
  Future<OnboardingPermissionStatus> requestNotification() async =>
      OnboardingPermissionStatus.granted;

  @override
  Future<bool> openSystemSettings() async => true;
}

Widget _app() {
  final getIt = GetIt.I;
  if (getIt.isRegistered<OnboardingIntroCubit>()) {
    getIt.unregister<OnboardingIntroCubit>();
  }
  getIt.registerSingleton<OnboardingIntroCubit>(_FakeIntroCubit());
  if (getIt.isRegistered<OnboardingPermissionCubit>()) {
    getIt.unregister<OnboardingPermissionCubit>();
  }
  getIt.registerFactory<OnboardingPermissionCubit>(
    () => OnboardingPermissionCubit(_FakePermissionRepository()),
  );
  addTearDown(() {
    if (getIt.isRegistered<OnboardingIntroCubit>()) {
      getIt.unregister<OnboardingIntroCubit>();
    }
    if (getIt.isRegistered<OnboardingPermissionCubit>()) {
      getIt.unregister<OnboardingPermissionCubit>();
    }
  });

  return MaterialApp(
    locale: const Locale('id'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: QurafyTheme.light,
    home: const OnboardingIntroPage(),
  );
}

/// Cukup frame untuk menyelesaikan initialize() logo dan play logo.
Future<void> _pumpPage(WidgetTester tester) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(_app());
  await _pumpFrames(tester);
  await tester.pump();
}

Future<void> _pumpFrames(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

/// Lepas pohon lebih awal supaya timer playback ikut dibatalkan sebelum
/// invariant test memeriksa timer yang masih hidup.
Future<void> _disposeTree(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 10));
}

Finder _playerFinder(int playerId) => find.byWidgetPredicate(
  (widget) => widget is VideoPlayer && widget.controller.playerId == playerId,
);

VideoPlayer _player(WidgetTester tester, int playerId) =>
    tester.widget<VideoPlayer>(_playerFinder(playerId));

/// Opasitas lapisan video logo (1 penuh, 0 hanya video utama).
FadeTransition _logoFade(WidgetTester tester) => tester.widget<FadeTransition>(
  find.byKey(const ValueKey<String>('onboarding-logo-video')),
);

void main() {
  late _FakeVideoPlayerPlatform platform;
  late VideoPlayerPlatform previous;

  setUp(() {
    previous = VideoPlayerPlatform.instance;
    platform = _FakeVideoPlayerPlatform();
    VideoPlayerPlatform.instance = platform;
  });

  tearDown(() {
    VideoPlayerPlatform.instance = previous;
  });

  testWidgets('saat mulai hanya logo yang disiapkan dan diputar', (
    tester,
  ) async {
    await _pumpPage(tester);
    final logoId = platform.idForAsset(_logoAsset);

    // Hanya satu decoder: lapisan video utama belum dibuat sama sekali
    // selama video 1 berjalan.
    expect(platform.createdAssets.toList(), [_logoAsset]);
    expect(find.byType(VideoPlayer), findsOneWidget);
    expect(_playerFinder(logoId), findsOneWidget);
    expect(_logoFade(tester).opacity.value, 1.0);

    // Logo berjalan dari frame 0, sekali.
    expect(platform.playCount(logoId), 1);
    expect(_player(tester, logoId).controller.value.isPlaying, isTrue);
    expect(
      platform.calls
          .where(
            (c) => c.op == 'seek' && c.id == logoId && c.at == Duration.zero,
          )
          .length,
      1,
    );
    await _disposeTree(tester);
  });

  testWidgets(
    'logo selesai: main disiapkan (seek 0), lalu fade mulai dan main diputar',
    (tester) async {
      await _pumpPage(tester);
      final logoId = platform.idForAsset(_logoAsset);

      // Saat play(main) dikirim, fade logo sudah berjalan.
      AnimationStatus? fadeStatusAtMainPlay;
      platform.onPlay = (id) {
        if (id != logoId) {
          fadeStatusAtMainPlay = _logoFade(tester).opacity.status;
        }
      };

      platform.complete(logoId);
      await _pumpFrames(tester);
      await tester.pump();

      final mainId = platform.idForAsset(_mainAsset);
      // Video 1 tepat sekali, tidak ada replay.
      expect(platform.playCount(logoId), 1);
      // Video utama baru dibuat setelah logo berhenti di frame terakhirnya.
      expect(
        platform.indexOf('create', mainId),
        greaterThan(platform.indexOf('pause', logoId)),
      );
      // Frame pertama (seek 0) disiapkan sebelum play.
      expect(
        platform.indexOf('seek', mainId, Duration.zero),
        greaterThan(platform.indexOf('create', mainId)),
      );
      expect(
        platform.indexOf('seek', mainId, Duration.zero),
        lessThan(platform.indexOf('play', mainId)),
      );
      // Video 2 diputar tepat sekali, setelah fade dimulai.
      expect(platform.playCount(mainId), 1);
      expect(fadeStatusAtMainPlay, AnimationStatus.forward);

      // Setelah fade selesai: logo transparan, main berjalan.
      await tester.pump(const Duration(milliseconds: 200));
      expect(_logoFade(tester).opacity.value, 0.0);
      expect(_player(tester, mainId).controller.value.isPlaying, isTrue);
      expect(_player(tester, logoId).controller.value.isPlaying, isFalse);
      // Logo berhenti di frame terakhirnya: satu-satunya seek ke 0 adalah seek
      // awal sebelum logo diputar, bukan replay.
      expect(
        platform.calls
            .where(
              (c) => c.op == 'seek' && c.id == logoId && c.at == Duration.zero,
            )
            .length,
        1,
      );
      await _disposeTree(tester);
    },
  );

  testWidgets(
    'tidak ada lapisan kosong: logo menahan frame terakhir saat main disiapkan',
    (tester) async {
      await _pumpPage(tester);
      final logoId = platform.idForAsset(_logoAsset);
      // Decoder video utama ditahan supaya jendela "sedang disiapkan" bisa
      // diperiksa.
      platform.initGate = Completer<void>();

      platform.complete(logoId);
      await _pumpFrames(tester);
      await tester.pump();

      // Main sudah dibuat tetapi belum siap: lapisan logo tetap ter-mount di
      // frame terakhirnya, opasitas masih penuh, dan belum ada play.
      expect(platform.createdAssets.toList(), [_logoAsset, _mainAsset]);
      expect(find.byType(VideoPlayer), findsOneWidget);
      expect(_playerFinder(logoId), findsOneWidget);
      expect(_logoFade(tester).opacity.value, 1.0);
      // Logo berhenti (video_player sendiri menempatkannya di frame terakhir).
      expect(_player(tester, logoId).controller.value.isPlaying, isFalse);
      expect(platform.playCount(logoId), 1);
      // Tidak ada seek balik ke 0: frame terakhir yang bertahan.
      expect(
        platform.calls
            .where(
              (c) => c.op == 'seek' && c.id == logoId && c.at == Duration.zero,
            )
            .length,
        1,
      );

      platform.initGate!.complete();
      await _pumpFrames(tester);
      await tester.pump();

      final mainId = platform.idForAsset(_mainAsset);
      expect(platform.playCount(mainId), 1);
      await tester.pump(const Duration(milliseconds: 200));
      expect(_logoFade(tester).opacity.value, 0.0);
      // Lapisan logo tetap ter-mount (opacity 0), bukan dihapus.
      expect(_playerFinder(logoId), findsOneWidget);
      await _disposeTree(tester);
    },
  );

  testWidgets(
    'logo yang sudah selesai tidak diputar ulang saat resume/rebuild',
    (tester) async {
      await _pumpPage(tester);
      final logoId = platform.idForAsset(_logoAsset);
      platform.complete(logoId);
      await _pumpFrames(tester);
      await tester.pump();
      expect(platform.playCount(logoId), 1);

      // Aplikasi ke background lalu kembali.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await _pumpFrames(tester);
      await tester.pump();
      expect(platform.playCount(logoId), 1);

      // didChangeDependencies (perubahan MediaQuery) juga tidak boleh memutar
      // logo lagi.
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pump();
      await _pumpFrames(tester);
      await tester.pump();
      expect(platform.playCount(logoId), 1);
      expect(
        platform.calls
            .where(
              (c) => c.op == 'seek' && c.id == logoId && c.at == Duration.zero,
            )
            .length,
        1,
      );
      await _disposeTree(tester);
    },
  );

  testWidgets(
    'pindah ke slide 2 saat logo berjalan: main disiapkan, logo pudar',
    (tester) async {
      await _pumpPage(tester);
      final logoId = platform.idForAsset(_logoAsset);
      expect(platform.playCount(logoId), 1);

      await tester.drag(find.byType(PageView), const Offset(-400, 0));
      await tester.pumpAndSettle();

      final mainId = platform.idForAsset(_mainAsset);
      expect(
        platform.indexOf('seek', mainId, Duration.zero),
        isNot(-1),
        reason: 'video utama harus mulai dari frame pertama',
      );
      expect(platform.playCount(mainId), 1);
      expect(platform.playCount(logoId), 1);
      expect(platform.lastOpFor(logoId), 'pause');
      // Slide 2/3: hanya video utama yang terlihat.
      expect(_logoFade(tester).opacity.value, 0.0);
      expect(_player(tester, mainId).controller.value.isPlaying, isTrue);

      // Kembali ke slide 1 tidak memutar video 1 lagi.
      await tester.drag(find.byType(PageView), const Offset(400, 0));
      await tester.pumpAndSettle();
      expect(platform.playCount(logoId), 1);
      expect(_logoFade(tester).opacity.value, 0.0);
    },
  );

  testWidgets(
    'slide start journey menampilkan badge Pro tengah memakai TrophyBadge sovereign first_pro_member',
    (tester) async {
      await _pumpPage(tester);

      await tester.drag(find.byType(PageView), const Offset(-400, 0));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(PageView), const Offset(-400, 0));
      await tester.pumpAndSettle();

      final centerTrophyFinder = find.descendant(
        of: find.byType(TrophyRevealBadge),
        matching: find.byType(TrophyBadge),
      );
      expect(centerTrophyFinder, findsOneWidget);

      final centerTrophy = tester.widget<TrophyBadge>(centerTrophyFinder);
      final pro = milestoneTrophyByCode('first_pro_member')!;
      expect(centerTrophy.target, pro.target);
      expect(centerTrophy.tier, TrophyTier.legendary);
      expect(centerTrophy.achieved, isTrue);
      expect(centerTrophy.shape, TrophyShape.sovereign);
      expect(centerTrophy.icon, LucideIcons.crown);

      final railBadges = tester
          .widgetList<TrophyBadge>(find.byType(TrophyBadge))
          .toList();
      expect(railBadges, hasLength(7));
      expect(
        railBadges.any((badge) => badge.shape == TrophyShape.crown),
        isFalse,
      );
      expect(
        railBadges
            .where((badge) => badge.shape == TrophyShape.khatamCrown)
            .map((badge) => badge.crownCount),
        containsAll(<int?>[1, 3]),
      );
      expect(tester.takeException(), isNull);

      await _disposeTree(tester);
    },
  );
}
