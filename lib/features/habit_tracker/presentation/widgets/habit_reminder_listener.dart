import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/services/base_notification_presenter.dart';
import '../../domain/entities/habit_reminder.dart';

/// Meneruskan ketukan notifikasi pengingat habit ke layar Habit Tracker.
///
/// Dipasang di akar aplikasi karena notifikasi bisa membuka app dari keadaan
/// mati, sebelum layar habit sempat dibuat.
class HabitReminderListener extends StatefulWidget {
  final Widget child;

  const HabitReminderListener({super.key, required this.child});

  @override
  State<HabitReminderListener> createState() => _HabitReminderListenerState();
}

class _HabitReminderListenerState extends State<HabitReminderListener> {
  StreamSubscription<NotificationResponse>? _subscription;
  bool _launchHandled = false;

  @override
  void initState() {
    super.initState();
    _subscription = BaseNotificationPresenter.globalResponses.listen(
      _openHabit,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _consumeLaunch());
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _consumeLaunch() async {
    if (_launchHandled) return;
    _launchHandled = true;

    try {
      final details = await BaseNotificationPresenter.sharedPlugin
          ?.getNotificationAppLaunchDetails();
      final payload = details?.notificationResponse?.payload;
      if (details?.didNotificationLaunchApp != true || payload == null) return;
      _handlePayload(payload);
    } catch (error) {
      debugPrint('[HabitReminder] gagal membaca payload peluncuran: $error');
    }
  }

  void _openHabit(NotificationResponse response) {
    final payload = response.payload;
    if (payload != null) _handlePayload(payload);
  }

  void _handlePayload(String payload) {
    try {
      final decoded = jsonDecode(payload);
      if (decoded is! Map<String, dynamic>) return;
      if (decoded['type'] != HabitReminder.payloadType) {
        return;
      }
      AppRouter.router.go(AppRouter.habitTrackerPath);
    } catch (error) {
      debugPrint('[HabitReminder] payload tidak dikenal: $error');
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
