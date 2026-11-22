import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/design_system/mushaf_theme.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/widgets/cards/qf_form_card.dart';
import 'package:qurafy_app/core/widgets/qf_snack_bar.dart';
import 'package:qurafy_app/core/widgets/qf_paywall_bottom_sheet.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/entitlement_cubit.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/entitlement_state.dart';
import 'package:qurafy_app/features/quran/presentation/pages/tajweed_info_page.dart';
import 'package:qurafy_app/features/settings/domain/entities/user_settings.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/reciters/reciters_cubit.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/reciters/reciters_state.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_event.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_state.dart';
import 'package:qurafy_app/features/settings/presentation/widgets/arabic_font_selector.dart';
import 'package:qurafy_app/features/settings/presentation/widgets/arabic_font_size_slider.dart';
import 'package:qurafy_app/features/settings/presentation/widgets/audio_murottal_section.dart';
import 'package:qurafy_app/features/settings/presentation/widgets/reader_content_toggles.dart';
import 'package:qurafy_app/features/settings/presentation/widgets/reader_mode_selector.dart';
import 'package:qurafy_app/features/settings/presentation/widgets/reader_preview_card.dart';
import 'package:qurafy_app/features/settings/presentation/widgets/mushaf_theme_selector.dart';
import 'package:qurafy_app/features/settings/presentation/widgets/reciter_picker_bottom_sheet.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_state.dart';

class ReaderPreferencesPage extends StatelessWidget {
  /// `true` bila dibuka dari dalam pembaca. Mode bacaan sudah ditentukan
  /// halaman yang sedang terbuka, jadi tidak boleh diubah dari sini.
  final bool lockMode;

  const ReaderPreferencesPage({super.key, this.lockMode = false});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<RecitersCubit>()..loadReciters(),
      child: _ReaderPreferencesView(lockMode: lockMode),
    );
  }
}

class _ReaderPreferencesView extends StatefulWidget {
  final bool lockMode;

  const _ReaderPreferencesView({required this.lockMode});

  @override
  State<_ReaderPreferencesView> createState() => _ReaderPreferencesViewState();
}

class _ReaderPreferencesViewState extends State<_ReaderPreferencesView> {
  UserSettings? _overrideSettings;
  String? _selectedReciterName;
  String? _selectedReciterStyle;
  late final bool _isGuest;

  @override
  void initState() {
    super.initState();
    // Tamu tidak punya preferensi tersimpan di server: cukup mulai dari nilai
    // bawaan dan simpan perubahan di state selama sesi berjalan.
    _isGuest = context.read<AuthBloc>().state is! Authenticated;

    final bloc = context.read<SettingsBloc>();
    if (!_isGuest && bloc.state is SettingsInitial) {
      bloc.add(const LoadSettingsEvent());
    }
  }

  void _updateSettings(UserSettings updatedSettings) {
    setState(() {
      _overrideSettings = updatedSettings;
    });
  }

  void _handleSave(BuildContext context, UserSettings currentSettings) {
    final settingsToSave = _overrideSettings ?? currentSettings;

    // Apply Tajwid font conversion for backend: if Tajwid is enabled and font is uthmanic, convert to indopak
    final finalSettings =
        settingsToSave.showTajweed &&
            settingsToSave.arabicFontFamily == 'uthmanic'
        ? settingsToSave.copyWith(arabicFontFamily: 'indopak')
        : settingsToSave;

    context.read<SettingsBloc>().add(
      UpdateSettingsEvent(finalSettings, persist: !_isGuest),
    );
    Navigator.of(context).pop();
    QfSnackBar.success(
      context,
      _isGuest
          ? 'Preferensi disimpan untuk sesi ini.'
          : 'Preferensi bacaan berhasil disimpan.',
    );
  }

  void _openReciterPicker(
    BuildContext context,
    int currentReciterId,
    UserSettings settings,
  ) {
    ReciterPickerBottomSheet.show(
      context: context,
      selectedReciterId: currentReciterId,
      onReciterSelected: (reciter) {
        setState(() {
          _selectedReciterName = reciter.displayName;
          _selectedReciterStyle = reciter.style;
        });
        _updateSettings(settings.copyWith(recitationId: reciter.id));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return BlocBuilder<SettingsBloc, SettingsState>(
      builder: (context, state) {
        final serverSettings = (state is SettingsLoaded)
            ? state.settings
            : const UserSettings();

        final settings = _overrideSettings ?? serverSettings;

        final currentMode = settings.readerMode;
        final currentFontKey = settings.arabicFontFamily;
        final currentFontSize = settings.arabicFontSize;
        final showTranslation = settings.showTranslation;
        final showTransliteration = settings.showTransliteration;
        final showTajweed = settings.showTajweed;
        final recitationId = settings.recitationId;
        final isPageMode = currentMode == 'mushaf' || currentMode == 'page';

        // Jika Tajwid aktif dan font saat ini adalah Mushaf Madinah, ganti ke IndoPak
        final effectiveFontKey = showTajweed && currentFontKey == 'uthmanic'
            ? 'indopak'
            : currentFontKey;

        return BlocBuilder<RecitersCubit, RecitersState>(
          builder: (context, recitersState) {
            String reciterName = _selectedReciterName ?? '';
            String? reciterStyle = _selectedReciterStyle;
            if (recitersState is RecitersLoaded) {
              for (final r in recitersState.reciters) {
                if (r.id == recitationId) {
                  if (reciterName.isEmpty) {
                    reciterName = r.displayName;
                  }
                  reciterStyle ??= r.style;
                  break;
                }
              }
            }
            if (reciterName.isEmpty) {
              reciterName = 'Qari (ID: $recitationId)';
            }

            return Scaffold(
              backgroundColor: colors.paper,
              appBar: AppBar(
                backgroundColor: colors.paper,
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                scrolledUnderElevation: 0,
                leading: IconButton(
                  icon: Icon(LucideIcons.arrowLeft, color: colors.ink),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                titleSpacing: 0,
                title: Text(
                  'Preferensi Bacaan',
                  style: typography.heading.copyWith(
                    fontWeight: FontWeight.w500,
                    fontSize: 18.0,
                    color: colors.ink,
                  ),
                ),
                actions: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: TextButton(
                      onPressed: () => _handleSave(context, serverSettings),
                      style: TextButton.styleFrom(
                        foregroundColor: colors.accent,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      child: Text(
                        'Simpan',
                        style: typography.body.copyWith(
                          fontWeight: FontWeight.w600,
                          color: colors.accent,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              body: ListView(
                padding: const EdgeInsets.fromLTRB(
                  QurafySpacing.space5,
                  QurafySpacing.space2,
                  QurafySpacing.space5,
                  QurafySpacing.space8,
                ),
                children: [
                  Text(
                    'Sesuaikan bacaanmu',
                    style: typography.heading.copyWith(
                      color: colors.ink,
                      fontSize: 22.0,
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 6.0),
                  Text(
                    'Atur tampilan ayat, konten, dan qari murottal. '
                    'Perubahan langsung terlihat di pratinjau.',
                    style: typography.body.copyWith(
                      color: colors.muted,
                      fontSize: 13.5,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space5),

                  QfFormCard(
                    title: 'Audio murottal',
                    children: [
                      AudioMurottalSection(
                        reciterName: reciterName,
                        reciterStyle: reciterStyle,
                        reciterId: recitationId,
                        enabled: !widget.lockMode,
                        onSelectReciter: () =>
                            _openReciterPicker(context, recitationId, settings),
                      ),
                      if (widget.lockMode) ...[
                        const SizedBox(height: QurafySpacing.space2),
                        Text(
                          'Qari dikunci selama membaca. Untuk mengganti, '
                          'ubah sebelum membuka halaman atau surah.',
                          style: typography.caption.copyWith(
                            color: colors.muted,
                            fontSize: 12.0,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: QurafySpacing.space5),
                  ReaderPreviewCard(
                    settings: settings,
                    reciterName: reciterName,
                    reciterStyle: reciterStyle,
                    reciterId: recitationId,
                    mushafTheme: mushafThemeById(settings.mushafTheme),
                  ),
                  const SizedBox(height: QurafySpacing.space5),

                  QfFormCard(
                    title: 'Mode bacaan',
                    children: [
                      ReaderModeSelector(
                        currentMode: currentMode,
                        enabled: !widget.lockMode,
                        onModeChanged: (mode) {
                          _updateSettings(settings.copyWith(readerMode: mode));
                        },
                      ),
                      if (widget.lockMode) ...[
                        const SizedBox(height: QurafySpacing.space2),
                        Text(
                          'Mode bacaan dikunci selama membaca. Untuk '
                          'mengganti mode, ubah sebelum membuka halaman '
                          'atau surah.',
                          style: typography.caption.copyWith(
                            color: colors.muted,
                            fontSize: 12.0,
                            height: 1.4,
                          ),
                        ),
                      ],
                      if (isPageMode) ...[
                        const SizedBox(height: QurafySpacing.space3),
                        Text(
                          'Jenis khat dan ukuran teks hanya berlaku di mode '
                          'Per Ayat.',
                          style: typography.caption.copyWith(
                            color: colors.muted,
                            fontSize: 12.0,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (isPageMode) ...[
                    const SizedBox(height: QurafySpacing.space4),
                    QfFormCard(
                      title: 'Tema mushaf',
                      children: [
                        BlocBuilder<EntitlementCubit, EntitlementState>(
                          builder: (context, entitlement) {
                            return MushafThemeSelector(
                              selectedId: settings.mushafTheme,
                              isPro: entitlement.isPro,
                              onLockedTap: () =>
                                  QfPaywallBottomSheet.show(context: context),
                              onSelected: (id) {
                                _updateSettings(
                                  settings.copyWith(mushafTheme: id),
                                );
                              },
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: QurafySpacing.space4),

                  QfFormCard(
                    title: isPageMode ? 'Tampilan mushaf' : 'Teks ayat',
                    children: [
                      if (!isPageMode) ...[
                        ArabicFontSizeSlider(
                          currentFontSize: currentFontSize,
                          onFontSizeChanged: (newSize) {
                            _updateSettings(
                              settings.copyWith(arabicFontSize: newSize),
                            );
                          },
                        ),
                        const QfCardDivider(),
                      ],
                      ReaderToggleItem(
                        icon: LucideIcons.palette,
                        title: 'Tajwid berwarna',
                        subtitle: 'Beri warna pada huruf sesuai hukum tajwid',
                        value: showTajweed,
                        onChanged: (val) {
                          _updateSettings(settings.copyWith(showTajweed: val));
                        },
                        onInfoPressed: () => context.push(TajweedInfoPage.path),
                      ),
                      if (!isPageMode) ...[
                        const QfCardDivider(),
                        ArabicFontSelector(
                          currentFontKey: effectiveFontKey,
                          onFontSelected: (fontKey) {
                            final actualFontKey =
                                showTajweed && fontKey == 'uthmanic'
                                ? 'indopak'
                                : fontKey;
                            _updateSettings(
                              settings.copyWith(
                                arabicFontFamily: actualFontKey,
                              ),
                            );
                          },
                          disabledFontKeys: showTajweed
                              ? {'uthmanic'}
                              : const {},
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: QurafySpacing.space4),

                  QfFormCard(
                    title: 'Konten ayat',
                    children: [
                      ReaderContentToggles(
                        showTranslation: showTranslation,
                        showTransliteration: showTransliteration,
                        onTranslationChanged: (val) {
                          _updateSettings(
                            settings.copyWith(showTranslation: val),
                          );
                        },
                        onTransliterationChanged: (val) {
                          _updateSettings(
                            settings.copyWith(showTransliteration: val),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: QurafySpacing.space4),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
