import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/features/settings/domain/entities/user_settings.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_event.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_state.dart';
import 'package:qurafy_app/features/settings/presentation/widgets/arabic_font_selector.dart';
import 'package:qurafy_app/features/settings/presentation/widgets/arabic_font_size_slider.dart';
import 'package:qurafy_app/features/settings/presentation/widgets/audio_murottal_section.dart';
import 'package:qurafy_app/features/settings/presentation/widgets/reader_content_toggles.dart';
import 'package:qurafy_app/features/settings/presentation/widgets/reader_mode_selector.dart';
import 'package:qurafy_app/features/settings/presentation/widgets/reader_preferences_constants.dart';
import 'package:qurafy_app/features/settings/presentation/widgets/reader_preview_card.dart';
import 'package:qurafy_app/features/settings/presentation/widgets/reader_section_header.dart';
import 'package:qurafy_app/features/settings/presentation/widgets/reciter_picker_bottom_sheet.dart';

class ReaderPreferencesPage extends StatelessWidget {
  const ReaderPreferencesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const _ReaderPreferencesView();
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

  // Scroll & Floating Preview State
  bool _showFloatingPreview = false;
  bool _isFloatingHidden = false;

  // Audio Murottal State
  bool _showAudioPlayer = true;
  String _selectedReciterId = 'alafasy';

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

  String get _currentReciterName =>
      ReaderPreferencesConstants.getReciterName(_selectedReciterId);

  void _updateSettings(BuildContext context, UserSettings updatedSettings) {
    setState(() {
      _overrideSettings = updatedSettings;
    });
    context.read<SettingsBloc>().add(UpdateSettingsEvent(updatedSettings));
  }

  void _handleSave(BuildContext context) {
    if (_overrideSettings != null) {
      context.read<SettingsBloc>().add(UpdateSettingsEvent(_overrideSettings!));
    }
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Preferensi bacaan berhasil disimpan.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _openReciterPicker(BuildContext context) {
    ReciterPickerBottomSheet.show(
      context: context,
      selectedReciterId: _selectedReciterId,
      onReciterSelected: (reciterId) {
        setState(() {
          _selectedReciterId = reciterId;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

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
              onPressed: () => _handleSave(context),
              style: TextButton.styleFrom(
                foregroundColor: colors.accent,
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              child: Text(
                'Simpan',
                style: typography.body.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.accent,
                  fontSize: 15.0,
                ),
              ),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(color: colors.edgeSoft, height: 1),
        ),
      ),
      body: BlocBuilder<SettingsBloc, SettingsState>(
        builder: (context, state) {
          final baseSettings = state is SettingsLoaded
              ? state.settings
              : const UserSettings();
          final settings = _overrideSettings ?? baseSettings;

          final currentFontKey = settings.arabicFontFamily;
          final currentFontSize = settings.arabicFontSize;
          final showTranslation = settings.showTranslation;
          final showTransliteration = settings.showTransliteration;
          final currentMode = settings.readerMode;

          return Stack(
            children: [
              // Main Scrollable Form List
              ListView(
                controller: _scrollController,
                padding: EdgeInsets.fromLTRB(
                  16,
                  12,
                  16,
                  MediaQuery.of(context).padding.bottom + 320,
                ),
                children: [
                  // 1. In-line Hero Preview Card at Top
                  ReaderPreviewCard(
                    settings: settings,
                    showAudioPlayer: _showAudioPlayer,
                    reciterName: _currentReciterName,
                  ),
                  const SizedBox(height: 20),

                  // 2. Tampilan Halaman
                  const ReaderSectionHeader(title: 'TAMPILAN HALAMAN'),
                  const SizedBox(height: 8),
                  ReaderModeSelector(
                    currentMode: currentMode,
                    onModeChanged: (mode) {
                      _updateSettings(
                        context,
                        settings.copyWith(readerMode: mode),
                      );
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
                        context,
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
                        context,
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
                        context,
                        settings.copyWith(showTranslation: val),
                      );
                    },
                    onTransliterationChanged: (val) {
                      _updateSettings(
                        context,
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
                    reciterName: _currentReciterName,
                    onToggleAudioPlayer: (val) {
                      setState(() {
                        _showAudioPlayer = val;
                      });
                    },
                    onSelectReciter: () => _openReciterPicker(context),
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
                          reciterName: _currentReciterName,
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
          );
        },
      ),
    );
  }
}
