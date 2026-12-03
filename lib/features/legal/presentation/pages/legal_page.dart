import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../../core/constants/app_env.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../settings/presentation/bloc/settings_bloc.dart';
import '../../../settings/presentation/bloc/settings_state.dart';

/// Satu layar webview untuk dokumen legal (privasi & ketentuan).
///
/// Dipakai dua rute berbeda; isi dokumen sepenuhnya milik situs Qurafy, jadi
/// tidak ada state domain yang perlu dikelola aplikasi.
class LegalPage extends StatefulWidget {
  static const String privacyPath = '/legal/privacy';
  static const String termsPath = '/legal/terms';

  /// Membangun URL untuk halaman legal dengan query parameter bahasa dan tema.
  static String buildLegalUrl({
    required String path,
    String? language,
    String? theme,
  }) {
    final base = Uri.parse('${AppEnv.webBaseUrl}$path');
    final queryParameters = Map<String, String>.from(base.queryParameters);
    if (language != null && language.isNotEmpty) {
      queryParameters['lang'] = language;
    }
    if (theme != null && theme.isNotEmpty) {
      queryParameters['theme'] = theme;
    }
    if (queryParameters.isEmpty) {
      return base.toString();
    }
    return base.replace(queryParameters: queryParameters).toString();
  }

  static String privacyUrl({String? language, String? theme}) =>
      buildLegalUrl(path: '/webview/privacy', language: language, theme: theme);

  static String termsUrl({String? language, String? theme}) =>
      buildLegalUrl(path: '/webview/terms', language: language, theme: theme);

  final String title;
  final String? url;
  final String? path;

  const LegalPage({super.key, required this.title, this.url, this.path})
    : assert(
        url != null || path != null,
        'Either url or path must be provided',
      );

  @override
  State<LegalPage> createState() => _LegalPageState();
}

class _LegalPageState extends State<LegalPage> {
  late final WebViewController _controller;
  double _progress = 0;
  bool _isLoading = true;
  bool _hasError = false;
  String _currentLoadedUrl = '';

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (progress) {
            if (!mounted) return;
            setState(() => _progress = (progress / 100).clamp(0.05, 0.95));
          },
          onPageStarted: (_) {
            if (!mounted) return;
            setState(() {
              _progress = 0.05;
              _isLoading = true;
              _hasError = false;
            });
          },
          onPageFinished: (_) {
            if (!mounted) return;
            setState(() {
              _progress = 1;
              _isLoading = false;
            });
          },
          onWebResourceError: (error) {
            if (!mounted || error.isForMainFrame == false) return;
            setState(() {
              _hasError = true;
              _isLoading = false;
            });
          },
        ),
      );

    if (widget.url != null) {
      _currentLoadedUrl = widget.url!;
      _controller.loadRequest(Uri.parse(_currentLoadedUrl));
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.url == null && widget.path != null) {
      final targetUrl = _resolveTargetUrl();
      if (_currentLoadedUrl != targetUrl) {
        _currentLoadedUrl = targetUrl;
        _controller.loadRequest(Uri.parse(_currentLoadedUrl));
      }
    }
  }

  String _resolveTargetUrl() {
    if (widget.url != null) return widget.url!;

    String theme = 'light';
    try {
      final settingsState = context.read<SettingsBloc>().state;
      if (settingsState is SettingsLoaded) {
        theme = settingsState.settings.theme;
      }
    } catch (_) {
      final brightness = Theme.of(context).brightness;
      theme = brightness == Brightness.dark ? 'dark' : 'light';
    }

    final locale = View.of(context).platformDispatcher.locale;
    final lang = locale.languageCode == 'en' ? 'en' : 'id';

    return LegalPage.buildLegalUrl(
      path: widget.path!,
      language: lang,
      theme: theme,
    );
  }

  Future<void> _goBack() async {
    if (await _controller.canGoBack()) {
      await _controller.goBack();
      return;
    }
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final title = switch (widget.path) {
      LegalPage.privacyPath => l10n.legalPrivacyTitle,
      LegalPage.termsPath => l10n.legalTermsTitle,
      _ => widget.title,
    };

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.ink, size: 20),
          tooltip: context.l10n.legalBackTooltip,
          onPressed: _goBack,
        ),
        title: Text(
          title,
          style: typography.heading.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.ink,
            fontSize: 18.0,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: AnimatedOpacity(
            opacity: _isLoading ? 1 : 0,
            duration: const Duration(milliseconds: 250),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: _progress),
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 2,
                backgroundColor: colors.edgeSoft,
                valueColor: AlwaysStoppedAnimation<Color>(colors.accent),
              ),
            ),
          ),
        ),
      ),
      body: _hasError
          ? _ErrorView(
              onRetry: () {
                final urlToLoad = _currentLoadedUrl.isNotEmpty
                    ? _currentLoadedUrl
                    : _resolveTargetUrl();
                _controller.loadRequest(Uri.parse(urlToLoad));
              },
            )
          : WebViewWidget(controller: _controller),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final VoidCallback onRetry;

  const _ErrorView({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Center(
      child: Padding(
        padding: QurafySpacing.all6,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.cloudOff, size: 32, color: colors.faint),
            const SizedBox(height: QurafySpacing.space3),
            Text(
              context.l10n.legalLoadFailedTitle,
              style: typography.body.copyWith(
                color: colors.ink,
                fontWeight: FontWeight.w600,
                fontSize: 15.0,
              ),
            ),
            const SizedBox(height: QurafySpacing.space1),
            Text(
              context.l10n.legalLoadFailedSubtitle,
              textAlign: TextAlign.center,
              style: typography.body.copyWith(
                color: colors.muted,
                fontSize: 13.0,
              ),
            ),
            const SizedBox(height: QurafySpacing.space5),
            QfButton(label: context.l10n.commonRetry, onPressed: onRetry),
          ],
        ),
      ),
    );
  }
}
