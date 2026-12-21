import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_section_label.dart';
import '../../../../core/widgets/inputs/qf_text_field.dart';
import '../../../../core/widgets/qf_skeleton.dart';
import '../../domain/entities/zakat_calculation.dart';
import '../bloc/zakat_bloc.dart';
import '../bloc/zakat_event.dart';
import '../bloc/zakat_state.dart';

final NumberFormat _number = NumberFormat('#,##0.00', 'id_ID');
final NumberFormat _groupFormat = NumberFormat('#,###', 'id_ID');

/// Menyisipkan titik ribuan saat pengguna mengetik dan menjaga posisi kursor
/// relatif terhadap jumlah digit di kirinya.
class _ThousandsInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return const TextEditingValue();

    final formatted = _groupFormat.format(int.parse(digits));
    final caretText = newValue.text.substring(
      0,
      newValue.selection.baseOffset.clamp(0, newValue.text.length),
    );
    final digitsBeforeCaret = caretText.replaceAll(RegExp(r'\D'), '').length;

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(
        offset: _offsetAfterDigits(formatted, digitsBeforeCaret),
      ),
    );
  }

  int _offsetAfterDigits(String text, int digitCount) {
    if (digitCount <= 0) return 0;
    var seen = 0;
    for (var i = 0; i < text.length; i++) {
      final isDigit = text.codeUnitAt(i) >= 48 && text.codeUnitAt(i) <= 57;
      if (!isDigit) continue;
      seen++;
      if (seen == digitCount) return i + 1;
    }
    return text.length;
  }
}

int _readAmount(String value) =>
    int.tryParse(value.replaceAll(RegExp(r'\D'), '')) ?? 0;

/// Layar kalkulator zakat: pilih jenis harta, isi nominal dan harga emas,
/// lihat hasil.
///
/// Tanpa kartu pembungkus: judul, isian, dan angka hasil duduk langsung di atas
/// `paper` dengan satu garis pemisah tipis, mengikuti bahasa visual halaman
/// Kiblat.
class ZakatCalculatorPage extends StatelessWidget {
  const ZakatCalculatorPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ZakatBloc>(
      create: (_) => getIt<ZakatBloc>()..add(const ZakatGoldPriceRequested()),
      child: const _ZakatCalculatorView(),
    );
  }
}

class _ZakatCalculatorView extends StatefulWidget {
  const _ZakatCalculatorView();

  @override
  State<_ZakatCalculatorView> createState() => _ZakatCalculatorViewState();
}

class _ZakatCalculatorViewState extends State<_ZakatCalculatorView> {
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _goldPrice = TextEditingController();

  @override
  void dispose() {
    _amount.dispose();
    _goldPrice.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

    return BlocListener<ZakatBloc, ZakatState>(
      listenWhen: (previous, current) =>
          previous.isFetchingGoldPrice && !current.isFetchingGoldPrice,
      listener: (context, state) {
        if (state.hasGoldPriceFetchError) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(content: Text(context.l10n.zakatGoldPriceFetchError)),
            );
          return;
        }
        if (state.goldPricePerGram <= 0) return;
        _goldPrice.text = _groupFormat.format(state.goldPricePerGram);
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              QurafySpacing.space5,
              QurafySpacing.space1,
              QurafySpacing.space5,
              QurafySpacing.space6,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                  padding: EdgeInsets.zero,
                  alignment: Alignment.centerLeft,
                  icon: Icon(
                    LucideIcons.arrowLeft,
                    color: colors.ink,
                    size: 20,
                  ),
                  onPressed: () => context.pop(),
                ),
                const SizedBox(height: QurafySpacing.space4),
                Text(
                  l10n.zakatTitle,
                  style: typography.heading.copyWith(
                    color: colors.ink,
                    fontSize: 24.0,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space2),
                Text(
                  l10n.zakatSubtitle,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.5,
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space6),

                QfSectionLabel(l10n.zakatWealthAmountLabel),
                const SizedBox(height: QurafySpacing.space2),
                QfTextField(
                  controller: _amount,
                  hint: '0',
                  keyboardType: TextInputType.number,
                  inputFormatters: [_ThousandsInputFormatter()],
                  style: typography.heading.copyWith(
                    color: colors.ink,
                    fontSize: 28.0,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.5,
                  ),
                  hintStyle: typography.heading.copyWith(
                    color: colors.faint,
                    fontSize: 28.0,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.5,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: QurafySpacing.space3,
                    vertical: QurafySpacing.space4,
                  ),
                  prefixIcon: Padding(
                    padding: const EdgeInsets.only(
                      left: QurafySpacing.space3,
                      right: QurafySpacing.space2,
                    ),
                    child: Center(
                      widthFactor: 1.0,
                      child: Text(
                        'Rp',
                        style: typography.body.copyWith(
                          color: colors.muted,
                          fontSize: 16.0,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                  ),
                  onChanged: (value) => context.read<ZakatBloc>().add(
                    ZakatAmountChanged(_readAmount(value)),
                  ),
                ),
                const SizedBox(height: QurafySpacing.space2),
                Text(
                  l10n.zakatWealthAmountHint,
                  style: typography.caption.copyWith(
                    color: colors.faint,
                    fontSize: 11.5,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space6),

                QfSectionLabel(l10n.zakatGoldPriceLabel),
                const SizedBox(height: QurafySpacing.space2),
                BlocSelector<ZakatBloc, ZakatState, bool>(
                  selector: (state) => state.isFetchingGoldPrice,
                  builder: (context, isFetching) {
                    if (isFetching) {
                      return const QfShimmer(
                        child: QfSkeleton(height: 48.0, borderRadius: 12.0),
                      );
                    }
                    return QfTextField(
                      controller: _goldPrice,
                      hint: '0',
                      keyboardType: TextInputType.number,
                      inputFormatters: [_ThousandsInputFormatter()],
                      prefixIcon: Padding(
                        padding: const EdgeInsets.only(
                          left: QurafySpacing.space3,
                          right: QurafySpacing.space2,
                        ),
                        child: Center(
                          widthFactor: 1.0,
                          child: Text(
                            'Rp',
                            style: typography.body.copyWith(
                              color: colors.muted,
                              fontSize: 15.0,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                      ),
                      onChanged: (value) => context.read<ZakatBloc>().add(
                        ZakatGoldPriceChanged(_readAmount(value)),
                      ),
                    );
                  },
                ),
                const SizedBox(height: QurafySpacing.space2),
                BlocSelector<
                  ZakatBloc,
                  ZakatState,
                  ({
                    bool loading,
                    String? error,
                    String? errorCode,
                    bool fetchError,
                  })
                >(
                  selector: (state) => (
                    loading: state.isFetchingGoldPrice,
                    error: state.errorMessage,
                    errorCode: state.errorCode,
                    fetchError: state.hasGoldPriceFetchError,
                  ),
                  builder: (context, status) {
                    if (status.loading) return const SizedBox.shrink();
                    final localizedError = switch (status.errorCode) {
                      'ZAKAT_AMOUNT_REQUIRED' => l10n.zakatAmountRequired,
                      'ZAKAT_GOLD_PRICE_REQUIRED' =>
                        l10n.zakatGoldPriceRequired,
                      _ => status.error,
                    };
                    final errorText =
                        localizedError ??
                        (status.fetchError
                            ? l10n.zakatGoldPriceFetchError
                            : null);
                    if (errorText == null) {
                      return Text(
                        l10n.zakatGoldPriceHint,
                        style: typography.caption.copyWith(
                          color: colors.faint,
                          fontSize: 11.5,
                        ),
                      );
                    }

                    return Text(
                      errorText,
                      style: typography.caption.copyWith(
                        color: colors.danger,
                        fontSize: 12.0,
                        fontWeight: FontWeight.w500,
                      ),
                    );
                  },
                ),
                BlocSelector<ZakatBloc, ZakatState, bool>(
                  selector: (state) => state.isFetchingGoldPrice,
                  builder: (context, isFetching) {
                    if (isFetching) return const SizedBox.shrink();
                    return Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => context.read<ZakatBloc>().add(
                          const ZakatGoldPriceRequested(forceRefresh: true),
                        ),
                        style: TextButton.styleFrom(
                          foregroundColor: colors.accent,
                          minimumSize: const Size(0, 40),
                          padding: const EdgeInsets.symmetric(
                            horizontal: QurafySpacing.space2,
                          ),
                        ),
                        child: Text(
                          l10n.zakatRefreshGoldPrice,
                          style: typography.caption.copyWith(
                            color: colors.accent,
                            fontSize: 12.0,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: QurafySpacing.space2),

                Divider(height: 1, thickness: 1, color: colors.edgeSoft),
                const SizedBox(height: QurafySpacing.space5),

                const _ZakatResult(),
                const SizedBox(height: QurafySpacing.space5),

                _MetaRow(
                  label: l10n.zakatRateLabel,
                  value: l10n.zakatRateValue,
                ),
                const SizedBox(height: QurafySpacing.space3),
                const _NisabRow(),
                const SizedBox(height: QurafySpacing.space6),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(LucideIcons.info, size: 14.0, color: colors.faint),
                    const SizedBox(width: QurafySpacing.space2),
                    Expanded(
                      child: Text(
                        l10n.zakatDisclaimer,
                        style: typography.caption.copyWith(
                          color: colors.faint,
                          fontSize: 11.5,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Angka zakat terhitung; satu-satunya bagian yang berubah saat hasil berubah.
class _ZakatResult extends StatelessWidget {
  const _ZakatResult();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

    return BlocSelector<ZakatBloc, ZakatState, ZakatCalculation?>(
      selector: (state) => state.calculation,
      builder: (context, calculation) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.zakatDueLabel,
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: QurafySpacing.space2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                'Rp',
                style: typography.heading.copyWith(
                  color: colors.muted,
                  fontSize: 18.0,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(width: QurafySpacing.space2),
              Text(
                calculation == null
                    ? '0'
                    : _number.format(calculation.zakatAmount),
                style: typography.heading.copyWith(
                  color: colors.ink,
                  fontSize: 40.0,
                  fontWeight: FontWeight.w500,
                  letterSpacing: -1.0,
                  height: 1.0,
                ),
              ),
            ],
          ),
          if (calculation?.isDue ?? false) ...[
            const SizedBox(height: QurafySpacing.space2),
            Text(
              l10n.zakatBelowNisab,
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 11.5,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Baris nisab dalam rupiah, mengikuti harga emas yang diisi pengguna.
class _NisabRow extends StatelessWidget {
  const _NisabRow();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return BlocSelector<ZakatBloc, ZakatState, ZakatCalculation?>(
      selector: (state) => state.calculation,
      builder: (context, calculation) => _MetaRow(
        label: l10n.zakatNisabLabel,
        value: calculation == null
            ? l10n.zakatNotCalculated
            : 'Rp ${_number.format(calculation.nisab)}',
      ),
    );
  }
}

/// Baris informasi tanpa kartu: label tenang di kiri, nilai di kanan.
class _MetaRow extends StatelessWidget {
  final String label;
  final String value;

  const _MetaRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      children: [
        Text(
          label,
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 12.5,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: typography.caption.copyWith(
            color: colors.ink,
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
