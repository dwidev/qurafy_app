import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/qf_skeleton.dart';

import '../../domain/entities/notification_category.dart';
import '../../domain/entities/notification_item.dart';
import '../bloc/notification_list_bloc.dart';
import '../bloc/notification_list_event.dart';
import '../bloc/notification_list_state.dart';
import '../widgets/notification_item_card.dart';
import '../widgets/notification_list_skeleton.dart';
import '../widgets/notification_navigation.dart';

/// Label dan emblem tiap penyaring daftar.
///
/// Labelnya hidup di sini, bukan di `NotificationCategory`, karena ini kosakata
/// tampilan — kategori itu sendiri tetap hanya memegang nilai wire-nya.
///
/// Kuncinya harus mencakup seluruh [NotificationCategory.filterable]: chip-nya
/// dibangun dari daftar itu dan labelnya dibaca wajib. `recap` dan `kelompok`
/// tidak ada di sini karena keduanya bukan penyaring — ia tetap tampil di tab
/// "Semua" dengan ikonnya sendiri.
const Map<NotificationCategory, String> _categoryLabels = {
  NotificationCategory.reminder: 'Rencana Khatam',
  NotificationCategory.pencapaian: 'Pencapaian',
  NotificationCategory.hikmah: 'Hikmah',
};

/// Kelompok waktu pada daftar: Hari Ini, Kemarin, lalu tanggal yang lebih lama.
enum _DateBucket { today, yesterday, earlier }

/// Selisih **hari kalender** antara [dt] dan sekarang, dihitung setelah
/// keduanya dibawa ke waktu lokal.
///
/// Dua hal yang mudah salah di sini, dan keduanya pernah terjadi:
///
/// - `createdAt` dari server berbentuk UTC, sedangkan `DateTime.now()` lokal.
///   Tanpa `.toLocal()`, pemberitahuan yang tayang pukul 20:00 WIB dibaca
///   sebagai tanggal UTC kemarin, lalu dicap "KEMARIN" padahal baru saja tiba.
/// - Selisihnya dihitung dari tanggal kalendernya, bukan dari `Duration.inDays`.
///   `Duration` mengukur 24 jam, sedangkan pengguna menghitung pergantian hari;
///   tengah malam yang berbeda zona atau hari yang panjang karena DST akan
///   membuat keduanya tidak sepakat.
int _calendarDaysAgo(DateTime dt) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final local = dt.toLocal();
  final day = DateTime(local.year, local.month, local.day);
  return today.difference(day).inDays;
}

_DateBucket _bucketOf(DateTime dt) {
  final diff = _calendarDaysAgo(dt);
  if (diff <= 0) return _DateBucket.today;
  if (diff == 1) return _DateBucket.yesterday;
  return _DateBucket.earlier;
}

String _bucketLabel(_DateBucket bucket, DateTime sample) {
  switch (bucket) {
    case _DateBucket.today:
      return 'HARI INI';
    case _DateBucket.yesterday:
      return 'KEMARIN';
    case _DateBucket.earlier:
      const months = [
        'Januari',
        'Februari',
        'Maret',
        'April',
        'Mei',
        'Juni',
        'Juli',
        'Agustus',
        'September',
        'Oktober',
        'November',
        'Desember',
      ];
      // Juga dalam waktu lokal: pembaca melihat tanggal yang ia alami, bukan
      // tanggal UTC yang bisa berbeda satu hari dari kalender di tangannya.
      final local = sample.toLocal();
      return '${local.day} ${months[local.month - 1]} ${local.year}'
          .toUpperCase();
  }
}

class NotificationPage extends StatelessWidget {
  const NotificationPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          getIt<NotificationListBloc>()
            ..add(const NotificationListLoadRequested(null)),
      child: const _NotificationPageView(),
    );
  }
}

class _NotificationPageView extends StatefulWidget {
  const _NotificationPageView();

  @override
  State<_NotificationPageView> createState() => _NotificationPageViewState();
}

class _NotificationPageViewState extends State<_NotificationPageView> {
  final ScrollController _scrollController = ScrollController();

  /// Kategori yang sedang dipilih. Disimpan di sini, bukan dibaca dari state
  /// daftar, supaya chip yang aktif tetap benar saat daftar sedang memuat atau
  /// gagal dimuat.
  NotificationCategory? _category;

  /// Id baris yang sedang terbentang. Hanya satu pada satu waktu: membiarkan
  /// beberapa terbuka sekaligus membuat daftar berubah tinggi dan sulit
  /// dipindai, padahal yang dicari pengguna biasanya satu baris saja.
  String? _expandedId;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.position.pixels;

    if (currentScroll >= (maxScroll - 200)) {
      context.read<NotificationListBloc>().add(
        const NotificationListLoadMoreRequested(),
      );
    }
  }

  void _selectCategory(NotificationCategory? category) {
    if (_category == category) return;
    setState(() {
      _category = category;
      // Baris yang terbuka belum tentu ada pada kategori berikutnya; menutupnya
      // menghindari keadaan "ada yang terbuka tetapi tidak terlihat".
      _expandedId = null;
    });
    context.read<NotificationListBloc>().add(
      NotificationListLoadRequested(category),
    );
  }

  void _reload() {
    context.read<NotificationListBloc>().add(
      NotificationListLoadRequested(_category),
    );
  }

  /// Ketukan pertama membentangkan baris, ketukan berikutnya menutupnya.
  ///
  /// Baris yang untuk pertama kali dibentangkan sekaligus ditandai terbaca:
  /// membentangkan berarti pengguna sedang membacanya, jadi menunggu ketukan
  /// lain untuk mengakui hal itu hanya menunda tanpa alasan.
  void _toggleExpanded(NotificationItem item) {
    final isOpening = _expandedId != item.id;
    setState(() => _expandedId = isOpening ? item.id : null);

    if (isOpening && !item.isRead) {
      context.read<NotificationListBloc>().add(
        NotificationReadToggled(id: item.id, category: item.category),
      );
    }
  }

  /// Tindakan tombol aksi: tandai terbaca bila perlu, lalu buka tujuannya.
  ///
  /// Berbeda dari [_toggleExpanded], di sini baris tidak ditutup — pengguna
  /// sedang menuju ke tempat lain, dan menutup barisnya hanya akan membuat
  /// daftar melompat saat ia kembali.
  void _openItem(NotificationItem item) {
    final bloc = context.read<NotificationListBloc>();

    if (!item.isRead) {
      bloc.add(NotificationReadToggled(id: item.id, category: item.category));
    }

    final target = item.target;
    if (target != null) openNotificationTarget(context, target);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.ink, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Pemberitahuan',
          style: typography.heading.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.ink,
            fontSize: 18.0,
          ),
        ),
        actions: [
          BlocBuilder<NotificationListBloc, NotificationListState>(
            buildWhen: (previous, current) =>
                _unreadCount(previous) != _unreadCount(current),
            builder: (context, state) {
              if (_unreadCount(state) == 0) return const SizedBox.shrink();
              return TextButton(
                onPressed: () => context.read<NotificationListBloc>().add(
                  const NotificationAllReadRequested(),
                ),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: QurafySpacing.space4,
                  ),
                  minimumSize: const Size(0, 40),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  'Tandai dibaca',
                  style: typography.label.copyWith(
                    color: colors.accent,
                    fontWeight: FontWeight.w600,
                    fontSize: 13.0,
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: BlocConsumer<NotificationListBloc, NotificationListState>(
        listenWhen: (previous, current) {
          if (current is! NotificationListLoaded) return false;
          if (previous is! NotificationListLoaded) {
            return current.actionError != null;
          }
          return current.actionError != previous.actionError;
        },
        listener: (context, state) {
          if (state is! NotificationListLoaded) return;
          final message = state.actionError;
          if (message == null) return;

          // Alasan penolakan datang dari server apa adanya; aplikasi tidak
          // menyusun ulang kalimatnya.
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(content: Text(message), backgroundColor: colors.ink),
            );
          context.read<NotificationListBloc>().add(
            const NotificationClearFeedback(),
          );
        },
        builder: (context, state) => Column(
          children: [
            _filterBar(colors, typography),
            Expanded(child: _buildBody(state, colors, typography)),
          ],
        ),
      ),
    );
  }

  static int _unreadCount(NotificationListState state) {
    if (state is! NotificationListLoaded) return 0;
    return state.items.where((item) => !item.isRead).length;
  }

  Widget _filterBar(QurafyColors colors, QurafyTypography typography) {
    final tabs = <Widget>[
      _filterTab('Semua', null, colors, typography),
      for (final category in NotificationCategory.filterable)
        _filterTab(_categoryLabels[category]!, category, colors, typography),
    ];

    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.edgeSoft, width: 1)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          // Tiap tab sudah membawa padding horizontalnya sendiri
          // ([QurafySpacing.space3]); sisanya di sini supaya tepi **teks** tab
          // pertama jatuh tepat di garis tepi yang sama dengan judul dan kartu
          // di bawahnya. Tanpa pengurangan ini, teksnya akan menjorok masuk.
          horizontal: QurafySpacing.space5 - QurafySpacing.space3,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [for (final tab in tabs) tab],
        ),
      ),
    );
  }

  Widget _buildBody(
    NotificationListState state,
    QurafyColors colors,
    QurafyTypography typography,
  ) {
    if (state is NotificationListLoading) {
      return const QfShimmer(child: QfNotificationListSkeleton());
    }

    if (state is NotificationListError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(QurafySpacing.space8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(LucideIcons.alertCircle, size: 36, color: colors.muted),
              const SizedBox(height: QurafySpacing.space3),
              Text(
                state.message,
                style: typography.body.copyWith(color: colors.ink),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: QurafySpacing.space4),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: colors.ink,
                  foregroundColor: colors.paper,
                ),
                onPressed: _reload,
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    final items = state is NotificationListLoaded
        ? state.items
        : const <NotificationItem>[];
    final isLoadingMore =
        state is NotificationListLoaded && state.isLoadingMore;

    if (items.isEmpty) return _emptyState(colors, typography);

    // Susun ulang daftar menjadi kelompok tanggal + barisnya, lalu ratakan
    // kembali supaya `ListView` tetap bisa memasang tiap baris satu per satu.
    final entries = <_FeedEntry>[];
    _DateBucket? currentBucket;
    for (var index = 0; index < items.length; index++) {
      final bucket = _bucketOf(items[index].createdAt);
      if (bucket != currentBucket) {
        currentBucket = bucket;
        entries.add(_FeedHeader(_bucketLabel(bucket, items[index].createdAt)));
      }
      // Baris terakhir sebuah kelompok adalah baris yang kelompoknya berbeda
      // dengan baris berikutnya, atau baris terakhir pada daftar.
      final isLastOfGroup =
          index == items.length - 1 ||
          _bucketOf(items[index + 1].createdAt) != bucket;
      entries.add(_FeedItem(items[index], index, isLastOfGroup));
    }
    if (isLoadingMore) entries.add(const _FeedLoading());

    return RefreshIndicator(
      onRefresh: () async => _reload(),
      child: ListView.builder(
        controller: _scrollController,
        // Selalu bisa digulir, supaya tarik-untuk-menyegarkan tetap bekerja
        // saat daftarnya hanya satu baris.
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: QurafySpacing.space8),
        itemCount: entries.length,
        itemBuilder: (context, index) {
          final entry = entries[index];
          return switch (entry) {
            _FeedHeader(:final label) => _sectionHeader(
              label,
              colors,
              typography,
            ),
            _FeedItem(:final item, :final position, :final isLastOfGroup) =>
              NotificationItemCard(
                item: item,
                isLast: isLastOfGroup,
                isExpanded: _expandedId == item.id,
                onTap: () => _toggleExpanded(item),
                onAction: () => _openItem(item),
              ).animate().fadeIn(
                duration: 300.ms,
                delay: (position * 40).ms,
                curve: Curves.easeOut,
              ),
            _FeedLoading() => const Padding(
              padding: EdgeInsets.symmetric(vertical: QurafySpacing.space4),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
          };
        },
      ),
    );
  }

  /// Judul kelompok tanggal. Jarak atasnya jauh lebih besar daripada jarak
  /// antar-baris supaya batas kelompok terasa tanpa perlu garis pemisah.
  ///
  /// Tanpa garis di mana pun, inilah satu-satunya penanda struktur yang tersisa
  /// di layar ini — karena itu jaraknya yang lapang, bukan hiasannya.
  Widget _sectionHeader(
    String label,
    QurafyColors colors,
    QurafyTypography typography,
  ) {
    return Padding(
      // Ruang atas jauh lebih besar daripada ruang bawah: jarak antar-kelompok
      // yang lebar inilah yang menggantikan batas visual seperti garis atau
      // kotak.
      //
      // Ruang bawahnya bukan sekadar penyetel rasa: baris pertama tidak lagi
      // membawa padding atasnya sendiri, jadi jarak inilah yang memisahkan
      // judul kelompok dari baris pertamanya.
      padding: EdgeInsets.only(
        left: QurafySpacing.space5,
        right: QurafySpacing.space5,
        top: QurafySpacing.space6,
        bottom: QurafySpacing.space4,
      ),
      child: Text(
        label,
        style: typography.caption.copyWith(
          color: colors.faint,
          fontWeight: FontWeight.w500,
          fontSize: 11.0,
          letterSpacing: 1.1,
        ),
      ),
    );
  }

  Widget _emptyState(QurafyColors colors, QurafyTypography typography) {
    final hasFilter = _category != null;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(QurafySpacing.space8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: colors.edgeSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(
                hasFilter ? LucideIcons.filterX : LucideIcons.bellOff,
                size: 26,
                color: colors.faint,
              ),
            ),
            const SizedBox(height: QurafySpacing.space4),
            Text(
              hasFilter
                  ? 'Tidak ada di kategori ini'
                  : 'Belum ada pemberitahuan',
              style: typography.body.copyWith(
                fontWeight: FontWeight.bold,
                color: colors.ink,
                fontSize: 15.0,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              hasFilter
                  ? 'Coba pilih kategori lain, atau lihat semua pemberitahuan.'
                  : 'Pengingat rencana, pencapaian, dan mutiara ayat akan '
                        'tampil di sini.',
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 12.5,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            if (hasFilter) ...[
              const SizedBox(height: QurafySpacing.space4),
              TextButton(
                onPressed: () => _selectCategory(null),
                style: TextButton.styleFrom(foregroundColor: colors.accent),
                child: const Text('Lihat Semua'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Tab penyaring berbasis teks, bukan chip berkotak.
  ///
  /// Yang aktif ditandai oleh warna, berat huruf, dan garis bawah tipis; yang
  /// tidak aktif diam. Tidak ada latar atau border — penyaring adalah soal
  /// tipografi, bukan kartu kecil.
  Widget _filterTab(
    String label,
    NotificationCategory? category,
    QurafyColors colors,
    QurafyTypography typography,
  ) {
    final isSelected = _category == category;
    return InkWell(
      onTap: () => _selectCategory(category),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: QurafySpacing.space3),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                vertical: QurafySpacing.space3,
              ),
              child: AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOut,
                style: typography.label.copyWith(
                  color: isSelected ? colors.ink : colors.faint,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  fontSize: 13.0,
                ),
                child: Text(label),
              ),
            ),
            // Garis bawah selebar teks tab. Saat tidak aktif ia bening, bukan
            // hilang — supaya tinggi tab tetap dan labelnya tidak bergeser saat
            // pilihan berpindah.
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOut,
              height: 2,
              decoration: BoxDecoration(
                color: isSelected ? colors.ink : Colors.transparent,
                borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Satu entri pada feed yang sudah diratakan: header tanggal, kartu, atau
/// indikator muat.
sealed class _FeedEntry {
  const _FeedEntry();
}

class _FeedHeader extends _FeedEntry {
  final String label;
  const _FeedHeader(this.label);
}

class _FeedItem extends _FeedEntry {
  final NotificationItem item;

  /// Posisi asli pada daftar item — dipakai untuk menunda animasi masuk supaya
  /// barisnya muncul bergiliran, bukan serentak.
  final int position;

  /// Baris terakhir pada kelompoknya, sehingga garis pemisahnya dimatikan.
  final bool isLastOfGroup;

  const _FeedItem(this.item, this.position, this.isLastOfGroup);
}

class _FeedLoading extends _FeedEntry {
  const _FeedLoading();
}
