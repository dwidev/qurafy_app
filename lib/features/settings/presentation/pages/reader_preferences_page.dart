import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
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
import 'package:qurafy_app/features/settings/presentation/widgets/reader_section_header.dart';
import 'package:qurafy_app/features/settings/presentation/widgets/reciter_picker_bottom_sheet.dart';

class ReaderPreferencesPage extends StatelessWidget {
  const ReaderPreferencesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<RecitersCubit>()..loadReciters(),
      child: const _ReaderPreferencesView(),
    );
  }
}

class _ReaderPreferencesView extends StatefulWidget {
  const _ReaderPreferencesView();

  @override
  State<_ReaderPreferencesView> createState() => _ReaderPreferencesViewState();
}

class _ReaderPreferencesViewState extends State<_ReaderPreferencesView> {
  late final ScrollController _scrollController;
  UserSettings? _overrideSettings;
  String? _selectedReciterName;

  bool _showFloatingPreview = false;
  bool _isFloatingHidden = false;
  bool _showAudioPlayer = true;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);

    final bloc = context.read<SettingsBloc>();
    if (bloc.state is SettingsInitial) {
      bloc.add(const LoadSettingsEvent());
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final offset = _scrollController.offset;
    final shouldShow = offset > 120.0;
    if (shouldShow != _showFloatingPreview) {
      setState(() {
        _showFloatingPreview = shouldShow;
      });
    }
  }

  void _updateSettings(UserSettings updatedSettings) {
    setState(() {
      _overrideSettings = updatedSettings;
    });
  }

  void _handleSave(BuildContext context, UserSettings currentSettings) {
    final settingsToSave = _overrideSettings ?? currentSettings;
    context.read<SettingsBloc>().add(UpdateSettingsEvent(settingsToSave));
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Preferensi bacaan berhasil disimpan.'),
        duration: Duration(seconds: 2),
      ),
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
        final recitationId = settings.recitationId;

        return BlocBuilder<RecitersCubit, RecitersState>(
          builder: (context, recitersState) {
            String reciterName = _selectedReciterName ?? '';
            if (reciterName.isEmpty && recitersState is RecitersLoaded) {
              for (final r in recitersState.reciters) {
                if (r.id == recitationId) {
                  reciterName = r.displayName;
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
                leading: IconButton(
                  icon: Icon(LucideIcons.arrowLeft, color: colors.ink),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                title: Text(
                  'Preferensi Bacaan',
                  style: typography.heading.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 18.0,
                    color: colors.ink,
                  ),
                ),
                centerTitle: true,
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
                          fontWeight: FontWeight.bold,
                          color: colors.accent,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              body: Stack(
                children: [
                  ListView(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                    children: [
                      // 1. Live Preview Card at Top
                      ReaderPreviewCard(
                        settings: settings,
                        showAudioPlayer: _showAudioPlayer,
                        reciterName: reciterName,
                        isFloatingHidden: _isFloatingHidden,
                        onToggleHide: () {
                          setState(() {
                            _isFloatingHidden = !_isFloatingHidden;
                          });
                        },
                      ),
                      const SizedBox(height: 24),

                      // 2. Reader Mode Selector
                      const ReaderSectionHeader(title: 'MODE PEMBACA'),
                      const SizedBox(height: 8),
                      ReaderModeSelector(
                        currentMode: currentMode,
                        onModeChanged: (mode) {
                          _updateSettings(settings.copyWith(readerMode: mode));
                        },
                      ),
                      const SizedBox(height: 24),

                      // 3. Arabic Font Family Selector
                      const ReaderSectionHeader(title: 'JENIS KHAT ARAB'),
                      const SizedBox(height: 8),
                      ArabicFontSelector(
                        currentFontKey: currentFontKey,
                        onFontSelected: (fontKey) {
                          _updateSettings(
                            settings.copyWith(arabicFontFamily: fontKey),
                          );
                        },
                      ),
                      const SizedBox(height: 24),

                      // 4. Arabic Font Size Slider
                      const ReaderSectionHeader(title: 'UKURAN TEKS ARAB'),
                      const SizedBox(height: 8),
                      ArabicFontSizeSlider(
                        currentFontSize: currentFontSize,
                        onFontSizeChanged: (newSize) {
                          _updateSettings(
                            settings.copyWith(arabicFontSize: newSize),
                          );
                        },
                      ),
                      const SizedBox(height: 24),

                      // 5. Content Elements (Translation & Transliteration)
                      const ReaderSectionHeader(title: 'KONTEN AYAT'),
                      const SizedBox(height: 8),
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
                      const SizedBox(height: 24),

                      // 6. Audio Murottal Settings
                      const ReaderSectionHeader(title: 'AUDIO MUROTTAL'),
                      const SizedBox(height: 8),
                      AudioMurottalSection(
                        showAudioPlayer: _showAudioPlayer,
                        reciterName: reciterName,
                        onToggleAudioPlayer: (val) {
                          setState(() {
                            _showAudioPlayer = val;
                          });
                        },
                        onSelectReciter: () =>
                            _openReciterPicker(context, recitationId, settings),
                      ),
                    ],
                  ),

                  // Floating Bottom Animated Preview Bar
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: MediaQuery.of(context).padding.bottom,
                    child: IgnorePointer(
                      ignoring: !_showFloatingPreview,
                      child: AnimatedSlide(
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeInOutCubic,
                        offset: _showFloatingPreview
                            ? (_isFloatingHidden
                                  ? const Offset(0, 0.78)
                                  : Offset.zero)
                            : const Offset(0, 1.4),
                        child: AnimatedOpacity(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeInOut,
                          opacity: _showFloatingPreview ? 1.0 : 0.0,
                          child: GestureDetector(
                            onTap: _isFloatingHidden
                                ? () {
                                    setState(() {
                                      _isFloatingHidden = false;
                                    });
                                  }
                                : null,
                            behavior: HitTestBehavior.opaque,
                            child: ReaderPreviewCard(
                              settings: settings,
                              showAudioPlayer: _showAudioPlayer,
                              reciterName: reciterName,
                              isFloatingHidden: _isFloatingHidden,
                              onToggleHide: () {
                                setState(() {
                                  _isFloatingHidden = !_isFloatingHidden;
                                });
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
