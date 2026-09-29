import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/nav/qf_settings_tile.dart';

/// Sakelar "tetap diingatkan selama jeda".
///
/// Menyalakannya menyimpang dari perilaku bawaan: pengingat terus tiba saat
/// rencana sedang dijeda. Penjelasannya ditulis apa adanya supaya pilihannya
/// tidak mengejutkan.
class RemindDuringPauseTile extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const RemindDuringPauseTile({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        QfSettingsTile(
          title: 'Tetap diingatkan selama jeda',
          subtitle: value
              ? 'Pengingat terus tiba meski rencana dijeda'
              : 'Pengingat berhenti selama rencana dijeda',
          trailing: Switch.adaptive(
            value: value,
            activeTrackColor: colors.accent,
            onChanged: onChanged,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            QurafySpacing.space4,
            0,
            QurafySpacing.space4,
            QurafySpacing.space3,
          ),
          child: Text(
            'Saat jeda berakhir, satu pesan singkat dikirim untuk menyambut '
            'kembali — menggantikan pengingat harian hari itu.',
            style: typography.caption.copyWith(
              color: colors.faint,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}
