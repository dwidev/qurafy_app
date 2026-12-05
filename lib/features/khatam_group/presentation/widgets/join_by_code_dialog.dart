import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';

import '../../domain/entities/group_invite_code.dart';
import '../../domain/entities/khatam_group.dart';
import '../bloc/my_group/my_group_bloc.dart';
import '../l10n/khatam_group_labels.dart';

/// Panjang kode undangan (`docs/api-contract.md` §3.20.7): 6 karakter base32.
const int _codeLength = kInviteCodeLength;

/// Hasil gabung dari [JoinByCodeDialog]: grup + pesan sekali-pakai.
class JoinByCodeResult {
  final KhatamGroup group;
  final String? message;

  const JoinByCodeResult(this.group, {this.message});
}

/// Dialog "Gabung dengan kode" (`docs` §5).
///
/// Pengguna mengetik **kode unik** grup (6 karakter base32, mis. `A2B3C4`) pada
/// kotak bergaya OTP. **Tak ada tombol** — begitu karakter keenam masuk, dialog
/// langsung **bergabung otomatis** lewat [JoinGroupEvent] ke [MyGroupBloc];
/// grup hasil gabung dikembalikan ke pemanggil. Karena tak ada endpoint
/// "lihat grup dari kode", kode langsung dipakai untuk join dan server yang
/// memutuskan sah atau tidak.
///
/// **Rencana pribadi selalu diteruskan** (`personalPlanAction: keep`) — tak ada
/// pilihan jeda/tetap jalan; rencana pribadi pengguna tetap berjalan di samping
/// grup. Menutup jalur ini menghapus satu keputusan yang membingungkan di momen
/// yang seharusnya cepat.
///
/// Sajiannya dialog tengah yang ringkas — bukan bottom sheet — supaya fokus
/// pada satu isian pendek dan terasa seperti prompt cepat, bukan panel besar.
class JoinByCodeDialog extends StatefulWidget {
  const JoinByCodeDialog({super.key});

  /// Menampilkan dialog dan mengembalikan grup yang diikuti, atau `null` bila
  /// dibatalkan.
  static Future<JoinByCodeResult?> show(BuildContext context) {
    return showDialog<JoinByCodeResult>(
      context: context,
      builder: (_) => BlocProvider(
        create: (_) => GetIt.I<MyGroupBloc>(),
        child: const JoinByCodeDialog(),
      ),
    );
  }

  @override
  State<JoinByCodeDialog> createState() => _JoinByCodeDialogState();
}

class _JoinByCodeDialogState extends State<JoinByCodeDialog> {
  /// Kode terkumpul (maksimum [_codeLength] karakter, selalu huruf besar).
  String _code = '';

  /// Pesan galat dari server saat kode tak dikenali, atau `null`.
  String? _error;

  /// Aksi gabung sedang berjalan.
  bool _isSubmitting = false;

  /// Bergabung lewat kode. Karena tak ada lookup-by-code, kode langsung dipakai
  /// untuk join; server yang memutuskan sah atau tidak. Hasil ditangani lewat
  /// [BlocListener] pada [MyGroupBloc].
  void _join() {
    final code = _code.trim();
    if (code.length < _codeLength) return;
    if (_isSubmitting) return;
    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    context.read<MyGroupBloc>().add(
      JoinGroupEvent(
        code: code,
        // Selalu "tetap jalan" — tanpa pilihan jeda (`docs` §5).
        personalPlanAction: PersonalPlanAction.keep,
      ),
    );
  }

  /// Kode berubah dari kotak OTP. Begitu penuh (6 karakter), langsung gabung —
  /// tak ada tombol; mengetik karakter terakhir adalah pemicunya.
  void _onCodeChanged(String value) {
    final normalized = value.toUpperCase();
    setState(() {
      _code = normalized;
      if (_error != null) _error = null;
    });
    if (normalized.length == _codeLength) {
      _join();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return BlocListener<MyGroupBloc, MyGroupState>(
      listener: (context, state) {
        if (!mounted) return;
        switch (state) {
          case MyGroupLoaded(:final group, :final message):
            Navigator.of(context)
                .pop(JoinByCodeResult(group, message: message));
          case MyGroupFailure(:final message, :final code):
            setState(() {
              _isSubmitting = false;
              _error = localizedKhatamGroupError(context.l10n, code, message);
            });
          default:
            break;
        }
      },
      child: Dialog(
        backgroundColor: colors.surface,
        insetPadding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space5,
          vertical: QurafySpacing.space6,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20.0),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420.0),
          child: SingleChildScrollView(
            child: Padding(
              padding: QurafySpacing.all5,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Header(onClose: () => Navigator.of(context).pop()),
                  const SizedBox(height: QurafySpacing.space6),

                  _OtpCodeField(
                    value: _code,
                    enabled: !_isSubmitting,
                    hasError: _error != null,
                    onChanged: _onCodeChanged,
                    onSubmitted: _join,
                  ),

                  const SizedBox(height: QurafySpacing.space4),
                  // Satu baris status di bawah kotak: menghubungkan (spinner) /
                  // galat. Karena tak ada tombol, di sinilah umpan baliknya.
                  if (_isSubmitting)
                    _StatusLine.connecting(
                      colors: colors,
                      typography: typography,
                      label: context.l10n.khatamGroupConnecting,
                    )
                  else if (_error != null)
                    _ErrorNotice(message: _error!),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Baris status ringkas di bawah kotak kode.
class _StatusLine extends StatelessWidget {
  final String label;
  final bool isBusy;
  final QurafyColors colors;
  final QurafyTypography typography;

  const _StatusLine({
    required this.label,
    required this.isBusy,
    required this.colors,
    required this.typography,
  });

  const _StatusLine.connecting({
    required QurafyColors colors,
    required QurafyTypography typography,
    required String label,
  }) : this(label: label, isBusy: true, colors: colors, typography: typography);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (isBusy) ...[
          SizedBox(
            width: 14.0,
            height: 14.0,
            child: CircularProgressIndicator(
              strokeWidth: 1.8,
              valueColor: AlwaysStoppedAnimation<Color>(colors.muted),
            ),
          ),
          const SizedBox(width: QurafySpacing.space2),
        ],
        Text(
          label,
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 12.5,
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  final VoidCallback onClose;

  const _Header({required this.onClose});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n.khatamGroupJoinWithCode,
                style: typography.heading.copyWith(
                  color: colors.ink,
                  fontWeight: FontWeight.w700,
                  fontSize: 18.0,
                ),
              ),
              const SizedBox(height: 2.0),
              Text(
                context.l10n.khatamGroupJoinWithCodeBody,
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: QurafySpacing.space2),
        GestureDetector(
          onTap: onClose,
          behavior: HitTestBehavior.opaque,
          child: Container(
            width: 32.0,
            height: 32.0,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.edgeSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(LucideIcons.x, size: 17.0, color: colors.body),
          ),
        ),
      ],
    );
  }
}

/// Isian kode bergaya OTP: satu kotak per karakter (§3.20.7, 6 karakter).
///
/// Satu [TextField] tak-terlihat menampung seluruh input (menyokong tempel,
/// IME, dan kursor dengan benar); kotak-kotak di atasnya hanya **menampilkan**
/// tiap karakter. Ketukan di mana pun memfokuskan field tersembunyi itu.
class _OtpCodeField extends StatefulWidget {
  final String value;
  final bool enabled;
  final bool hasError;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmitted;

  const _OtpCodeField({
    required this.value,
    required this.enabled,
    required this.hasError,
    required this.onChanged,
    required this.onSubmitted,
  });

  @override
  State<_OtpCodeField> createState() => _OtpCodeFieldState();
}

class _OtpCodeFieldState extends State<_OtpCodeField> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller.text = widget.value;
    // Kotak aktif ikut berubah saat fokus masuk/keluar.
    _focusNode.addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(covariant _OtpCodeField oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Selaraskan controller bila nilai berubah dari luar (mis. reset).
    if (widget.value != _controller.text) {
      _controller.text = widget.value;
      _controller.selection = TextSelection.collapsed(
        offset: _controller.text.length,
      );
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChanged);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onFocusChanged() => setState(() {});

  /// Karakter index yang sedang ditunggu (posisi kursor) — dipakai menandai
  /// kotak "aktif".
  int get _activeIndex => widget.value.length.clamp(0, _codeLength - 1);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return GestureDetector(
      // Ketuk di mana pun pada deretan kotak → fokuskan field tersembunyi.
      onTap: () {
        if (widget.enabled) _focusNode.requestFocus();
      },
      behavior: HitTestBehavior.opaque,
      child: Stack(
        children: [
          // Kotak-kotak visual — dilebarkan merata agar muat di layar sempit
          // (mis. 320px) tanpa luapan, dengan tinggi tetap.
          Row(
            children: [
              for (var i = 0; i < _codeLength; i++) ...[
                if (i > 0) const SizedBox(width: QurafySpacing.space2),
                Expanded(
                  child: _OtpBox(
                    char: i < widget.value.length ? widget.value[i] : '',
                    isActive:
                        widget.enabled &&
                        _focusNode.hasFocus &&
                        i == _activeIndex,
                    hasError: widget.hasError,
                    colors: colors,
                    typography: typography,
                  ),
                ),
              ],
            ],
          ),
          // Field asli, transparan, menutupi deretan — sumber keyboard & tempel.
          Positioned.fill(
            child: Opacity(
              opacity: 0.0,
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                enabled: widget.enabled,
                autofocus: true,
                showCursor: false,
                enableInteractiveSelection: false,
                keyboardType: TextInputType.visiblePassword,
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.go,
                maxLength: _codeLength,
                inputFormatters: [
                  // Hanya huruf/angka dari alfabet kode; buang sisanya.
                  FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')),
                  LengthLimitingTextInputFormatter(_codeLength),
                ],
                onChanged: (raw) {
                  final cleaned = _sanitize(raw);
                  if (cleaned != raw) {
                    _controller.value = TextEditingValue(
                      text: cleaned,
                      selection: TextSelection.collapsed(
                        offset: cleaned.length,
                      ),
                    );
                  }
                  widget.onChanged(cleaned);
                },
                onSubmitted: (_) => widget.onSubmitted(),
                decoration: const InputDecoration(
                  counterText: '',
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Buang karakter di luar alfabet kode & paksa huruf besar.
  String _sanitize(String raw) => sanitizeInviteCodeInput(raw);
}

/// Satu kotak karakter OTP.
class _OtpBox extends StatelessWidget {
  final String char;
  final bool isActive;
  final bool hasError;
  final QurafyColors colors;
  final QurafyTypography typography;

  const _OtpBox({
    required this.char,
    required this.isActive,
    required this.hasError,
    required this.colors,
    required this.typography,
  });

  @override
  Widget build(BuildContext context) {
    // Warna tepi: galat (tegas) > aktif (accent) > biasa.
    final Color borderColor = hasError
        ? colors.ink
        : (isActive ? colors.accent : colors.edge);
    final double borderWidth = isActive && !hasError ? 1.6 : 1.0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOut,
      height: 56.0,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isActive && !hasError ? colors.accentSoft : colors.surface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: borderColor, width: borderWidth),
      ),
      child: Text(
        char,
        style: typography.heading.copyWith(
          color: colors.ink,
          fontSize: 24.0,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Catatan galat ringkas di bawah kotak kode.
class _ErrorNotice extends StatelessWidget {
  final String message;

  const _ErrorNotice({required this.message});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      width: double.infinity,
      padding: QurafySpacing.all3,
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(LucideIcons.info, size: 14.0, color: colors.muted),
          const SizedBox(width: 6.0),
          Expanded(
            child: Text(
              message,
              style: typography.caption.copyWith(
                color: colors.body,
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
