import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';

/// Satu tujuan di menu pintasan atas dashboard.
///
/// [route] null berarti tujuannya belum ada: butir tetap tampil sebagai
/// penanda, tapi tidak bisa ditekan. [showsReciterAvatar] menukar ikon dengan
/// avatar qari berganti — dipakai pintasan murottal.
class DashboardShortcutItem {
  final String label;
  final IconData icon;
  final String? route;
  final bool showsReciterAvatar;

  const DashboardShortcutItem({
    required this.label,
    required this.icon,
    this.route,
    this.showsReciterAvatar = false,
  });
}

/// Empat kartu pintasan di puncak dashboard, tepat di atas kartu Jadwal/Habit.
///
/// Tiap tujuan punya kartunya sendiri agar sasaran ketuknya jelas. Isinya
/// sengaja datar tanpa gradasi dan tanpa ikon siluet raksasa: jatah satu massa
/// gelap per layar sudah dipakai kartu rencana, dan penanda dekoratif di sudut
/// kartu hanya menambah bising pada tombol yang tugasnya satu, yaitu membuka
/// tujuan.
///
/// Fitur yang sudah punya tab, terpasang di header, atau tampil sebagai tile
/// statistik tidak diulang di sini.
class DashboardShortcutMenu extends StatelessWidget {
  final ValueChanged<String> onTap;

  const DashboardShortcutMenu({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final items = <DashboardShortcutItem>[
      DashboardShortcutItem(
        label: l10n.homeShortcutMurottal,
        icon: LucideIcons.headphones,
        route: AppRouter.mediaPlayerPath,
        showsReciterAvatar: true,
      ),
      DashboardShortcutItem(
        label: l10n.homeShortcutSaved,
        icon: LucideIcons.bookmark,
        route: AppRouter.bookmarksPath,
      ),
      DashboardShortcutItem(
        label: l10n.homeShortcutZikir,
        icon: LucideIcons.circleDot,
        route: AppRouter.zikirCounterPath,
      ),
      DashboardShortcutItem(
        label: l10n.homeShortcutHifz,
        icon: LucideIcons.bookOpen,
        route: AppRouter.hifzPath,
      ),
      DashboardShortcutItem(
        label: l10n.homeShortcutInspiration,
        icon: LucideIcons.sparkles,
        route: AppRouter.inspirationPath,
      ),
    ];

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: QurafySpacing.space2),
            Expanded(
              child: _ShortcutCard(item: items[i], onTap: onTap),
            ),
          ],
        ],
      ),
    );
  }
}

/// Satu kartu pintasan: ikon garis di kiri atas, label di bawahnya.
///
/// Ikon tanpa bulatan latar supaya kartu hanya punya dua bahan, yaitu ikon dan
/// teks; latar tambahan di balik ikon membuat keempat kartu terbaca seperti
/// tombol aplikasi lain, bukan bagian dari halaman. Slot ikon dipatok setinggi
/// avatar qari agar label keempat kartu tetap sebaris walau murottal memakai
/// tumpukan avatar, bukan ikon.
class _ShortcutCard extends StatelessWidget {
  static const double _iconSlot = 20.0;

  final DashboardShortcutItem item;
  final ValueChanged<String> onTap;

  const _ShortcutCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final route = item.route;
    final enabled = route != null;

    return QfSurfaceCard(
      radius: 16.0,
      shadow: const [],
      padding: EdgeInsets.zero,
      onTap: enabled ? () => onTap(route) : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12.0, 10.0, 12.0, 11.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: _iconSlot,
              child: Align(
                alignment: Alignment.centerLeft,
                child: item.showsReciterAvatar
                    ? const _ReciterAvatarStack()
                    : Icon(
                        item.icon,
                        size: 18.0,
                        color: enabled ? colors.muted : colors.faint,
                      ),
              ),
            ),
            const SizedBox(height: 6.0),
            Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: typo.caption.copyWith(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: enabled ? colors.ink : colors.faint,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tiga lingkaran avatar qari yang duduk seperti facepile biasa, lalu keluar
/// satu per satu dari kiri ke kanan, lalu masuk lagi satu per satu. Tiap
/// siklus memakai tiga qari berikutnya, bergilir dari seluruh aset avatar qari.
///
/// Qari awal: Maher al-Muaiqly, Sa'd al-Ghamidi, dan Yasser ad-Dussary — id
/// sesuai `assets/images/reciters/{id}.jpg`. Ketiganya dipilih karena paling
/// dikenal pengguna aplikasi Quran, bukan qari yang sedang aktif.
///
/// Satu `AnimationController` 4 detik mengulang satu siklus: tahan sebentar,
/// keluar bertahap ke kiri, jeda kosong, lalu masuk bertahap dari kanan. Tiap
/// lingkaran memudar, mengecil ke 0,8, dan bergeser 10px memakai `easeOutCubic`,
/// jadi tidak ada bagian yang terpotong. Saat ketiganya sedang kosong, daftar
/// qari dimajukan tiga langkah supaya yang masuk adalah wajah baru.
///
/// Bila sistem meminta animasi dikurangi, tumpukan tampil diam.
///
/// shortcut: daftar id dipatok manual mengikuti isi folder aset; ganti dengan
/// `AssetManifest` bila aset qari mulai ditambah dari server.
class _ReciterAvatarStack extends StatefulWidget {
  const _ReciterAvatarStack();

  @override
  State<_ReciterAvatarStack> createState() => _ReciterAvatarStackState();
}

class _ReciterAvatarStackState extends State<_ReciterAvatarStack>
    with SingleTickerProviderStateMixin {
  static const List<int> _reciterIds = [
    159,
    13,
    97,
    1,
    2,
    3,
    4,
    5,
    6,
    7,
    8,
    9,
    10,
    11,
    12,
    15,
    17,
    18,
    22,
    104,
    161,
  ];

  static const int _count = 3;
  static const double _diameter = 20.0;
  static const double _overlap = 7.0;
  static const double _step = _diameter - _overlap;

  static const Duration _period = Duration(milliseconds: 4000);

  /// Fraksi satu siklus. Tiap lingkaran butuh [_fade] untuk keluar/masuk dan
  /// mulai [_stagger] lebih lambat dari lingkaran sebelumnya.
  static const double _exitStart = 0.18;
  static const double _enterStart = 0.58;
  static const double _stagger = 0.06;
  static const double _fade = 0.08;

  /// Jarak geser horizontal saat keluar/masuk. Kecil saja supaya lingkaran
  /// tidak menabrak kartu sebelah, cukup untuk memberi arah gerak.
  static const double _travel = 10.0;

  /// Titik antara keluar terakhir dan masuk pertama, saat ketiga lingkaran tidak
  /// terlihat sehingga daftar qari bisa dimajukan tanpa terlihat berkedip.
  static const double _swapAt = 0.52;

  late final AnimationController _controller;
  int _offset = 0;
  double _lastT = 0.0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _period)
      ..addListener(_onTick)
      ..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTick() {
    final t = _controller.value;
    if (_lastT < _swapAt && t >= _swapAt) {
      setState(() => _offset = (_offset + _count) % _reciterIds.length);
    }
    _lastT = t;
  }

  /// Kehadiran lingkaran ke-[i] pada waktu [t] (0..1 sepanjang satu siklus).
  double _presence(double t, int i) {
    final exit = _exitStart + i * _stagger;
    if (t < exit) return 1.0;
    if (t < exit + _fade) {
      return 1.0 - Curves.easeOutCubic.transform((t - exit) / _fade);
    }

    final enter = _enterStart + i * _stagger;
    if (t < enter) return 0.0;
    if (t < enter + _fade) {
      return Curves.easeOutCubic.transform((t - enter) / _fade);
    }
    return 1.0;
  }

  /// Geseran horizontal lingkaran ke-[i] pada waktu [t]: keluar ke kiri,
  /// masuk dari kanan, sejauh [_travel] dan ikut meluruh bersama opacity.
  double _dx(double t, int i) {
    final exit = _exitStart + i * _stagger;
    if (t >= exit && t < exit + _fade) {
      return -_travel * (1.0 - _presence(t, i));
    }

    final enter = _enterStart + i * _stagger;
    if (t >= enter && t < enter + _fade) {
      return _travel * (1.0 - _presence(t, i));
    }
    return 0.0;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    return SizedBox(
      width: _step * (_count - 1) + _diameter,
      height: _diameter,
      child: reduceMotion
          ? _pile(1.0, colors)
          : AnimatedBuilder(
              animation: _controller,
              builder: (context, _) => _pile(_controller.value, colors),
            ),
    );
  }

  /// Tumpukan tiga lingkaran; [t] menentukan fase keluar/masuknya.
  ///
  /// Digambar dari kanan ke kiri agar lingkaran kiri menimpa yang kanan seperti
  /// facepile biasa.
  Widget _pile(double t, QurafyColors colors) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        for (var i = _count - 1; i >= 0; i--)
          Positioned(
            left: i * _step,
            child: Opacity(
              key: ValueKey<String>(
                'reciter-fade-${_reciterIds[(_offset + i) % _reciterIds.length]}',
              ),
              opacity: _presence(t, i),
              child: Transform.translate(
                offset: Offset(_dx(t, i), 0.0),
                child: Transform.scale(
                  scale: 0.8 + 0.2 * _presence(t, i),
                  child: _avatar(
                    colors,
                    _reciterIds[(_offset + i) % _reciterIds.length],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _avatar(QurafyColors colors, int id) {
    return Container(
      width: _diameter,
      height: _diameter,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: colors.surface, width: 1.5),
      ),
      child: ClipOval(
        child: Image.asset(
          'assets/images/reciters/$id.jpg',
          width: _diameter,
          height: _diameter,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => Container(
            color: colors.edgeSoft,
            alignment: Alignment.center,
            child: Icon(
              LucideIcons.mic,
              size: _diameter * 0.5,
              color: colors.muted,
            ),
          ),
        ),
      ),
    );
  }
}
