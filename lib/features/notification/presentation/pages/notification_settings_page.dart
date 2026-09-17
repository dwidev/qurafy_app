import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/features/settings/presentation/widgets/settings_widgets.dart';

class NotificationSettingsPage extends StatefulWidget {
  const NotificationSettingsPage({super.key});

  @override
  State<NotificationSettingsPage> createState() =>
      _NotificationSettingsPageState();
}

class _NotificationSettingsPageState extends State<NotificationSettingsPage> {
  // Reading & Khatam reminders
  bool _khatamReminderEnabled = true;
  TimeOfDay _khatamReminderTime = const TimeOfDay(hour: 6, minute: 0);

  bool _eveningCatchUpEnabled = true;
  TimeOfDay _eveningCatchUpTime = const TimeOfDay(hour: 20, minute: 0);

  // Prayer Time reminders
  bool _prayerReminderEnabled = true;
  bool _subuhEnabled = true;
  bool _dzuhurEnabled = true;
  bool _asharEnabled = true;
  bool _maghribEnabled = true;
  bool _isyaEnabled = true;

  // Daily Wisdom & Inspiration
  bool _dailyWisdomEnabled = true;
  TimeOfDay _dailyWisdomTime = const TimeOfDay(hour: 7, minute: 0);

  Future<void> _selectTime(
    BuildContext context,
    TimeOfDay initialTime,
    ValueChanged<TimeOfDay> onTimeChanged,
  ) async {
    final colors = context.colors;
    final picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
      builder: (pickerContext, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: colors.ink,
              onPrimary: colors.paper,
              surface: colors.surface,
              onSurface: colors.ink,
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );

    if (picked != null) {
      onTimeChanged(picked);
    }
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute WIB';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.ink, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Pemberitahuan & Pengingat',
          style: typography.heading.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.ink,
            fontSize: 18,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: QurafySpacing.space4,
            vertical: QurafySpacing.space2,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Section: Khatam Plan Reminder
              Text(
                'TARGET KHATAM & BACAAN',
                style: typography.caption.copyWith(
                  color: colors.faint,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: QurafySpacing.space2),
              SettingsGroup(
                children: [
                  SettingsItem(
                    icon: LucideIcons.bookOpenCheck,
                    title: 'Pengingat Target Harian',
                    trailingWidget: CupertinoSwitch(
                      value: _khatamReminderEnabled,
                      activeTrackColor: colors.accent,
                      onChanged: (val) {
                        setState(() => _khatamReminderEnabled = val);
                      },
                    ),
                  ),
                  if (_khatamReminderEnabled)
                    SettingsItem(
                      icon: LucideIcons.clock,
                      title: 'Waktu Pengingat Utama',
                      trailingText: _formatTime(_khatamReminderTime),
                      onTap: () {
                        _selectTime(
                          context,
                          _khatamReminderTime,
                          (time) => setState(() => _khatamReminderTime = time),
                        );
                      },
                    ),
                  SettingsItem(
                    icon: LucideIcons.bellRing,
                    title: 'Pengingat Evaluasi Malam',
                    trailingWidget: CupertinoSwitch(
                      value: _eveningCatchUpEnabled,
                      activeTrackColor: colors.accent,
                      onChanged: (val) {
                        setState(() => _eveningCatchUpEnabled = val);
                      },
                    ),
                  ),
                  if (_eveningCatchUpEnabled)
                    SettingsItem(
                      icon: LucideIcons.clock,
                      title: 'Waktu Pengingat Malam',
                      trailingText: _formatTime(_eveningCatchUpTime),
                      onTap: () {
                        _selectTime(
                          context,
                          _eveningCatchUpTime,
                          (time) => setState(() => _eveningCatchUpTime = time),
                        );
                      },
                    ),
                ],
              ),
              const SizedBox(height: QurafySpacing.space4 + 4),

              // 2. Section: Prayer Times Reminder
              Text(
                'WAKTU SHOLAT & ADZAN',
                style: typography.caption.copyWith(
                  color: colors.faint,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: QurafySpacing.space2),
              SettingsGroup(
                children: [
                  SettingsItem(
                    icon: LucideIcons.bell,
                    title: 'Aktifkan Pengingat Sholat',
                    trailingWidget: CupertinoSwitch(
                      value: _prayerReminderEnabled,
                      activeTrackColor: colors.accent,
                      onChanged: (val) {
                        setState(() => _prayerReminderEnabled = val);
                      },
                    ),
                  ),
                  if (_prayerReminderEnabled) ...[
                    _buildPrayerToggleItem(
                      title: 'Subuh',
                      value: _subuhEnabled,
                      onChanged: (v) => setState(() => _subuhEnabled = v),
                      colors: colors,
                    ),
                    _buildPrayerToggleItem(
                      title: 'Dzuhur',
                      value: _dzuhurEnabled,
                      onChanged: (v) => setState(() => _dzuhurEnabled = v),
                      colors: colors,
                    ),
                    _buildPrayerToggleItem(
                      title: 'Ashar',
                      value: _asharEnabled,
                      onChanged: (v) => setState(() => _asharEnabled = v),
                      colors: colors,
                    ),
                    _buildPrayerToggleItem(
                      title: 'Maghrib',
                      value: _maghribEnabled,
                      onChanged: (v) => setState(() => _maghribEnabled = v),
                      colors: colors,
                    ),
                    _buildPrayerToggleItem(
                      title: 'Isya',
                      value: _isyaEnabled,
                      onChanged: (v) => setState(() => _isyaEnabled = v),
                      colors: colors,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: QurafySpacing.space4 + 4),

              // 3. Section: Daily Wisdom
              Text(
                'MUTIARA AYAT & TADABBUR',
                style: typography.caption.copyWith(
                  color: colors.faint,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: QurafySpacing.space2),
              SettingsGroup(
                children: [
                  SettingsItem(
                    icon: LucideIcons.sparkles,
                    title: 'Kutipan Ayat Harian',
                    trailingWidget: CupertinoSwitch(
                      value: _dailyWisdomEnabled,
                      activeTrackColor: colors.accent,
                      onChanged: (val) {
                        setState(() => _dailyWisdomEnabled = val);
                      },
                    ),
                  ),
                  if (_dailyWisdomEnabled)
                    SettingsItem(
                      icon: LucideIcons.clock,
                      title: 'Waktu Pengiriman',
                      trailingText: _formatTime(_dailyWisdomTime),
                      onTap: () {
                        _selectTime(
                          context,
                          _dailyWisdomTime,
                          (time) => setState(() => _dailyWisdomTime = time),
                        );
                      },
                    ),
                ],
              ),
              const SizedBox(height: QurafySpacing.space6),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPrayerToggleItem({
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
    required QurafyColors colors,
  }) {
    return SettingsItem(
      icon: LucideIcons.sunMedium,
      title: title,
      trailingWidget: CupertinoSwitch(
        value: value,
        activeTrackColor: colors.accent,
        onChanged: onChanged,
      ),
    );
  }
}
