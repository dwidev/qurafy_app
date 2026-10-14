import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/qf_skeleton.dart';

/// Kerangka baris pemberitahuan saat daftar sedang dimuat.
///
/// Barisnya sengaja polos dan tanpa kotak: kartu pemberitahuan memang berupa
/// baris editorial berpemisah tipis, jadi kerangkanya mengikuti — bukan
/// menampilkan kotak yang tidak akan pernah muncul.
class QfNotificationListSkeleton extends StatelessWidget {
  final int rows;

  const QfNotificationListSkeleton({super.key, this.rows = 6});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      children: [
        for (var index = 0; index < rows; index++)
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: QurafySpacing.space4,
              vertical: QurafySpacing.space4,
            ),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: colors.edgeSoft, width: 1),
              ),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: QfSkeleton(width: 18, height: 18, borderRadius: 4),
                ),
                SizedBox(width: QurafySpacing.space3 + 2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          QfSkeleton(width: 150, height: 13),
                          QfSkeleton(width: 40, height: 11),
                        ],
                      ),
                      SizedBox(height: 8),
                      QfSkeleton(width: double.infinity, height: 11),
                      SizedBox(height: 6),
                      QfSkeleton(width: 200, height: 11),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
