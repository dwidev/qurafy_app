import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../auth/domain/usecases/get_current_user_use_case.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/schedule_reflection.dart';
import '../../domain/usecases/decrypt_reflection_use_case.dart';

/// Modal dialog for viewing decrypted reflection notes in history.
class ReflectionHistoryDialog extends StatefulWidget {
  final ScheduleReflection reflection;
  final String dayText;

  const ReflectionHistoryDialog({
    super.key,
    required this.reflection,
    required this.dayText,
  });

  static Future<void> show(
    BuildContext context, {
    required ScheduleReflection reflection,
    required String dayText,
  }) {
    return showDialog(
      context: context,
      builder: (_) =>
          ReflectionHistoryDialog(reflection: reflection, dayText: dayText),
    );
  }

  @override
  State<ReflectionHistoryDialog> createState() =>
      _ReflectionHistoryDialogState();
}

class _ReflectionHistoryDialogState extends State<ReflectionHistoryDialog> {
  String? _decryptedText;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDecryptedContent();
  }

  Future<void> _loadDecryptedContent() async {
    final reflection = widget.reflection;
    if (reflection.encryptedContent == null ||
        reflection.encryptedContent!.isEmpty) {
      if (mounted) {
        setState(() {
          _decryptedText = null;
          _isLoading = false;
        });
      }
      return;
    }

    final getUserUseCase = getIt<GetCurrentUserUseCase>();
    final userResult = await getUserUseCase(const NoParams());
    final userId = userResult.fold((_) => null, (u) => u?.id);

    if (userId == null) {
      if (mounted) {
        setState(() {
          _decryptedText = 'Gagal memuat catatan (User tidak teridentifikasi).';
          _isLoading = false;
        });
      }
      return;
    }

    final decryptUseCase = getIt<DecryptReflectionUseCase>();
    final decryptResult = await decryptUseCase(
      DecryptReflectionParams(reflection: reflection, userId: userId),
    );

    if (mounted) {
      setState(() {
        _decryptedText = decryptResult.fold(
          (failure) => 'Gagal mendekripsi catatan.',
          (text) => text,
        );
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Dialog(
      backgroundColor: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20.0),
        side: BorderSide(color: colors.edgeSoft, width: 1.0),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Day + Close
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Catatan Refleksi • ${widget.dayText}',
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    padding: const EdgeInsets.all(4.0),
                    decoration: BoxDecoration(
                      color: colors.edgeSoft,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(LucideIcons.x, size: 16.0, color: colors.muted),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14.0),

            // Mood Header Pill
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12.0,
                vertical: 6.0,
              ),
              decoration: BoxDecoration(
                color: colors.accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(100.0),
                border: Border.all(
                  color: colors.accent.withValues(alpha: 0.3),
                  width: 1.0,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.reflection.feelingEmoji,
                    style: const TextStyle(fontSize: 16.0),
                  ),
                  const SizedBox(width: 6.0),
                  Text(
                    widget.reflection.feelingLabel.isNotEmpty
                        ? 'Hati terasa ${widget.reflection.feelingLabel.toLowerCase()}'
                        : 'Refleksi Tilawah',
                    style: TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.bold,
                      color: colors.accent,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14.0),

            // Content Area
            if (_isLoading)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24.0),
                child: Center(
                  child: SizedBox(
                    width: 20.0,
                    height: 20.0,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.0,
                      color: colors.accent,
                    ),
                  ),
                ),
              )
            else if (_decryptedText != null && _decryptedText!.isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14.0),
                decoration: BoxDecoration(
                  color: colors.paper,
                  borderRadius: BorderRadius.circular(12.0),
                  border: Border.all(color: colors.edgeSoft, width: 1.0),
                ),
                child: Text(
                  _decryptedText!,
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontSize: 13.0,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 10.0),
              Row(
                children: [
                  Icon(LucideIcons.lock, size: 11.0, color: colors.accent),
                  const SizedBox(width: 5.0),
                  Text(
                    'Didekripsi secara lokal dengan aman',
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 10.5,
                    ),
                  ),
                ],
              ),
            ] else
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12.0),
                child: Text(
                  'Hanya memilih perasaan tanpa menulis catatan tambahan.',
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.0,
                  ),
                ),
              ),

            const SizedBox(height: 16.0),
            SizedBox(
              width: double.infinity,
              height: 42.0,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: colors.ink,
                  foregroundColor: colors.paper,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10.0),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Tutup',
                  style: TextStyle(fontSize: 13.0, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
