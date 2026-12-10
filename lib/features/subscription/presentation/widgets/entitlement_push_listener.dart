import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/extensions/remote_message_extension.dart';
import '../../../../core/localization/locale_cubit.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/services/base_push_notification_service.dart';
import '../../../../core/services/entitlement_dirty_flag.dart';
import '../../../../core/services/entitlement_notification_presenter.dart';
import '../../../../core/storage/qurafy_preference_store.dart';
import '../cubit/entitlement_cubit.dart';
import '../entitlement_push_controller.dart';

/// Pekerjaan push langganan: menyegarkan entitlement saat peristiwa tiba,
/// menampilkan kabar masa tenggang, dan membuka layar kelola langganan saat
/// diketuk.
///
/// Dipasang di akar aplikasi karena peristiwa entitlement bisa tiba sebelum
/// layar mana pun yang memuat `EntitlementCubit` dibuka. Penanda latar
/// dikonsumsi saat aplikasi kembali ke depan.
class EntitlementPushListener extends StatefulWidget {
  final Widget child;

  const EntitlementPushListener({super.key, required this.child});

  /// Tujuan ketukan: layar kelola langganan, bukan Play langsung.
  static const String managePath = AppRouter.manageSubscriptionPath;

  @override
  State<EntitlementPushListener> createState() =>
      _EntitlementPushListenerState();
}

class _EntitlementPushListenerState extends State<EntitlementPushListener>
    with WidgetsBindingObserver {
  final _pushService = getIt<BasePushNotificationService>();
  final _presenter = getIt<EntitlementNotificationPresenter>();
  final _preferenceStore = getIt<QurafyPreferenceStore>();

  late final EntitlementPushController _controller;
  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;
  StreamSubscription<EntitlementNotificationAction>? _actionSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _controller = EntitlementPushController(
      refresh: _refreshNow,
      presenter: _presenter,
    );

    _foregroundSubscription = _pushService.onForegroundMessage.listen(
      (message) => _controller.handleForeground(
        message,
        isAppInForeground: _pushService.isAppInForeground,
      ),
    );
    _openedSubscription = FirebaseMessaging.onMessageOpenedApp
        .where((message) => message.isEntitlement)
        .listen((_) => _openManage());
    _actionSubscription = _presenter.onAction.listen((_) => _openManage());

    WidgetsBinding.instance.addPostFrameCallback((_) => _openFromLaunch());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _foregroundSubscription?.cancel();
    _openedSubscription?.cancel();
    _actionSubscription?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_consumeDirtyFlag());
  }

  Future<void> _openFromLaunch() async {
    final message = await getIt<BasePushNotificationService>()
        .getInitialPayload(
          (data) => data,
          accept: (data) => _pushService.isEntitlement(data),
        );
    if (message != null && mounted) _openManage();
  }

  Future<void> _refreshNow() {
    return context.read<EntitlementCubit>().refreshNow(
      language: context.read<LocaleCubit>().state.code,
    );
  }

  /// Peristiwa yang tiba saat aplikasi tidak di depan hanya meninggalkan
  /// penanda; penyegaran terjadi di sini, sekali, lalu penanda dibersihkan.
  Future<void> _consumeDirtyFlag() async {
    await EntitlementDirtyFlag.consume(_preferenceStore, _refreshNow);
  }

  void _openManage() {
    if (!mounted) return;
    AppRouter.router.push(EntitlementPushListener.managePath);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
