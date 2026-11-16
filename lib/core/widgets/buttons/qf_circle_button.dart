import 'package:flutter/material.dart';

/// Tombol tindakan berbentuk lingkaran dengan latar semi-transparan dan label opsional.
///
/// Umumnya dipakai di atas overlay gelap atau dialog modal untuk aksi pelengkap
/// seperti tombol tutup, bagikan, simpan, atau salin.
class QfCircleButton extends StatelessWidget {
  final IconData icon;
  final String? label;
  final VoidCallback onTap;
  final double size;
  final double iconSize;

  const QfCircleButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.label,
    this.size = 44.0,
    this.iconSize = 20.0,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: iconSize, color: Colors.white),
          ),
          if (label != null) ...[
            const SizedBox(height: 5.0),
            Text(
              label!,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
                color: Colors.white,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
