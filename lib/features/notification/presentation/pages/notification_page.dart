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
    setState(() => _category = category);
    context.read<NotificationListBloc>().add(
      NotificationListLoadRequested(category),
    );
  }

  void _reload() {
    context.read<NotificationListBloc>().add(
      NotificationListLoadRequested(_category),
    );
  }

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
          ),
        ),
        actions: [
          BlocBuilder<NotificationListBloc, NotificationListState>(
            buildWhen: (previous, current) =>
                _hasUnread(previous) != _hasUnread(current),
            builder: (context, state) {
              if (!_hasUnread(state)) return const SizedBox.shrink();
              return TextButton(
                onPressed: () => context.read<NotificationListBloc>().add(
                  const NotificationAllReadRequested(),
                ),
                child: Text(
                  'Tandai Dibaca',
                  style: typography.caption.copyWith(
                    color: colors.accent,
                    fontWeight: FontWeight.bold,
                    fontSize: 12.0,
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
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: QurafySpacing.space4,
                vertical: 8,
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _filterChip('Semua', null, colors, typography),
                    const SizedBox(width: 8),
                    _filterChip(
                      'Rencana Khatam',
                      NotificationCategory.reminder,
                      colors,
                      typography,
                    ),
                    const SizedBox(width: 8),
                    _filterChip(
                      'Pencapaian',
                      NotificationCategory.pencapaian,
                      colors,
                      typography,
                    ),
                    const SizedBox(width: 8),
                    _filterChip(
                      'Hikmah',
                      NotificationCategory.hikmah,
                      colors,
                      typography,
                    ),
                  ],
                ),
              ),
            ),
            Divider(color: colors.edgeSoft, height: 1),
            Expanded(child: _buildBody(state, colors, typography)),
          ],
        ),
      ),
    );
  }

  static bool _hasUnread(NotificationListState state) =>
      state is NotificationListLoaded && state.hasUnread;

  Widget _buildBody(
    NotificationListState state,
    QurafyColors colors,
    QurafyTypography typography,
  ) {
    if (state is NotificationListLoading) {
      return const Padding(
        padding: EdgeInsets.all(QurafySpacing.space4),
        child: QfShimmer(child: QfNotificationListSkeleton()),
      );
    }

    if (state is NotificationListError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(LucideIcons.alertCircle, size: 36, color: colors.muted),
              const SizedBox(height: 12),
              Text(
                state.message,
                style: typography.body.copyWith(color: colors.ink),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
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

    return RefreshIndicator(
      onRefresh: () async => _reload(),
      child: ListView.builder(
        controller: _scrollController,
        // Selalu bisa digulir, supaya tarik-untuk-menyegarkan tetap bekerja
        // saat daftarnya hanya satu baris.
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: items.length + (isLoadingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= items.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16.0),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            );
          }

          final item = items[index];
          return NotificationItemCard(
            item: item,
            onTap: () => _openItem(item),
          ).animate().fadeIn(
            duration: 300.ms,
            delay: (index * 40).ms,
            curve: Curves.easeOut,
          );
        },
      ),
    );
  }

  Widget _emptyState(QurafyColors colors, QurafyTypography typography) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: colors.edgeSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(LucideIcons.bellOff, size: 22, color: colors.faint),
            ),
            const SizedBox(height: 16),
            Text(
              'Belum ada pemberitahuan',
              style: typography.body.copyWith(
                fontWeight: FontWeight.bold,
                color: colors.ink,
                fontSize: 15.0,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Pengingat rencana, pencapaian, dan mutiara ayat akan tampil di '
              'sini.',
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 12.5,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterChip(
    String label,
    NotificationCategory? category,
    QurafyColors colors,
    QurafyTypography typography,
  ) {
    final isSelected = _category == category;
    return InkWell(
      onTap: () => _selectCategory(category),
      borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 6.0),
        decoration: BoxDecoration(
          color: isSelected ? colors.ink : colors.surface,
          borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
          border: Border.all(
            color: isSelected ? colors.ink : colors.edge,
            width: 1.0,
          ),
        ),
        child: Text(
          label,
          style: typography.caption.copyWith(
            color: isSelected ? colors.paper : colors.body,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            fontSize: 12.0,
          ),
        ),
      ),
    );
  }
}
