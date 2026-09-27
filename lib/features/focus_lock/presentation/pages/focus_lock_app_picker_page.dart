import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/di/injection.dart';

import '../../../../core/constants/focus_lock_status.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../domain/entities/focus_lock_app.dart';
import '../bloc/focus_lock_app_picker_bloc.dart';
import '../bloc/focus_lock_app_picker_event.dart';
import '../bloc/focus_lock_app_picker_state.dart';

/// Layar pemilihan aplikasi yang dikunci selama sesi baca. Khusus Android.
///
/// iOS tidak memakai layar ini: picker-nya milik sistem, dan daftar aplikasi
/// memang tidak pernah sampai ke Dart.
class FocusLockAppPickerPage extends StatelessWidget {
  const FocusLockAppPickerPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          getIt<FocusLockAppPickerBloc>()
            ..add(const FocusLockAppPickerLoadRequested()),
      child: const _FocusLockAppPickerView(),
    );
  }
}

class _FocusLockAppPickerView extends StatefulWidget {
  const _FocusLockAppPickerView();

  @override
  State<_FocusLockAppPickerView> createState() =>
      _FocusLockAppPickerViewState();
}

class _FocusLockAppPickerViewState extends State<_FocusLockAppPickerView>
    with WidgetsBindingObserver {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchController.dispose();
    super.dispose();
  }

  /// Izin Android hanya bisa dinyalakan di Pengaturan, dan tidak ada balikan
  /// apa pun saat user kembali. Satu-satunya cara tahu izinnya sudah menyala
  /// adalah membacanya ulang begitu app kembali ke depan.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;

    context.read<FocusLockAppPickerBloc>().add(
      const FocusLockAppPickerAuthRecheckRequested(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.ink),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Pilih Aplikasi',
          style: typography.heading.copyWith(
            fontWeight: FontWeight.bold,
            fontSize: 18.0,
            color: colors.ink,
          ),
        ),
        centerTitle: true,
      ),
      body: BlocConsumer<FocusLockAppPickerBloc, FocusLockAppPickerState>(
        listener: (context, state) {
          if (state is FocusLockAppPickerSaved && context.canPop()) {
            context.pop();
          }
        },
        builder: (context, state) {
          return switch (state) {
            FocusLockAppPickerReady() => _ReadyBody(
              state: state,
              searchController: _searchController,
            ),
            FocusLockAppPickerFailure(:final message) => _FailureBody(
              message: message,
            ),
            _ => const Center(
              child: SizedBox(
                width: 24.0,
                height: 24.0,
                child: CircularProgressIndicator(strokeWidth: 2.0),
              ),
            ),
          };
        },
      ),
    );
  }
}

class _FailureBody extends StatelessWidget {
  final String message;

  const _FailureBody({required this.message});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(QurafySpacing.space8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(LucideIcons.triangleAlert, color: colors.muted, size: 28),
            const SizedBox(height: QurafySpacing.space3),
            Text(
              message,
              textAlign: TextAlign.center,
              style: typography.body.copyWith(
                color: colors.muted,
                fontSize: 13.0,
                height: 1.5,
              ),
            ),
            const SizedBox(height: QurafySpacing.space4),
            QfButton(
              label: 'Coba Lagi',
              variant: QfButtonVariant.secondary,
              onPressed: () => context.read<FocusLockAppPickerBloc>().add(
                const FocusLockAppPickerLoadRequested(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReadyBody extends StatelessWidget {
  final FocusLockAppPickerReady state;
  final TextEditingController searchController;

  const _ReadyBody({required this.state, required this.searchController});

  @override
  Widget build(BuildContext context) {
    // Daftar aplikasi baru berarti kalau shield memang bisa dipasang. Tanpa
    // kedua izin Android, memilih aplikasi hanya menghasilkan pilihan yang
    // tersimpan tanpa penjaga, jadi yang ditampilkan lebih dulu adalah
    // langkah izinnya.
    if (!state.isAuthorized) {
      return _PermissionStep(authStatus: state.authStatus);
    }

    return Column(
      children: [
        _SearchField(controller: searchController),
        if (state.saveError != null) _SaveError(message: state.saveError!),
        Expanded(child: _AppList(state: state)),
        _SaveBar(state: state),
      ],
    );
  }
}

/// Langkah izin, satu-satunya isi layar selama izin Android belum lengkap.
///
/// Android tidak memberi tahu izin mana yang kurang, jadi keduanya ditawarkan
/// sekaligus: mengirim user ke Pengaturan yang salah lebih membingungkan
/// daripada dua pintasan berdampingan. Keduanya memang wajib, bukan pilihan.
///
/// Izin ini tidak punya dialog sistem. Satu-satunya jalan menyalakannya adalah
/// menekan tombol di sini, menyalakannya di Pengaturan Android, lalu kembali —
/// dan statusnya dibaca ulang saat app kembali ke depan.
class _PermissionStep extends StatelessWidget {
  final String authStatus;

  const _PermissionStep({required this.authStatus});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final copy = focusLockPermissionCopy(authStatus, isAndroid: true);
    final isSupported = authStatus != FocusLockAuthStatus.unsupported;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space6,
        QurafySpacing.space8,
        QurafySpacing.space6,
        QurafySpacing.space6,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(LucideIcons.shieldAlert, color: colors.muted, size: 32),
          const SizedBox(height: QurafySpacing.space4),
          Text(
            isSupported ? 'Aktifkan izin dulu' : 'Belum didukung',
            textAlign: TextAlign.center,
            style: typography.heading.copyWith(
              fontWeight: FontWeight.bold,
              fontSize: 18.0,
              color: colors.ink,
            ),
          ),
          const SizedBox(height: QurafySpacing.space3),
          Text(
            copy ?? 'Izin kunci aplikasi sudah lengkap.',
            textAlign: TextAlign.center,
            style: typography.body.copyWith(
              color: colors.body,
              fontSize: 14.0,
              height: 1.5,
            ),
          ),
          if (isSupported) ...[
            const SizedBox(height: QurafySpacing.space3),
            Text(
              'Android tidak punya dialog untuk kedua izin ini. Tombol di '
              'bawah membuka Pengaturan, lalu kembali ke Qurafy.',
              textAlign: TextAlign.center,
              style: typography.body.copyWith(
                color: colors.muted,
                fontSize: 13.0,
                height: 1.5,
              ),
            ),
            const SizedBox(height: QurafySpacing.space6),
            const _PermissionAction(
              label: 'Aktifkan Akses Pakai',
              reason: 'Supaya Qurafy tahu aplikasi mana yang sedang dibuka.',
              variant: QfButtonVariant.primary,
              settings: FocusLockPermissionSettings.usageAccess,
            ),
            const SizedBox(height: QurafySpacing.space4),
            const _PermissionAction(
              label: 'Aktifkan Overlay',
              reason: 'Supaya Qurafy bisa menutup aplikasi itu.',
              variant: QfButtonVariant.secondary,
              settings: FocusLockPermissionSettings.overlay,
            ),
            const SizedBox(height: QurafySpacing.space6),
            Text(
              'Riwayat pemakaian dibaca di perangkat ini saja, tidak dikirim '
              'ke mana pun.',
              textAlign: TextAlign.center,
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 12.0,
                height: 1.5,
              ),
            ),
            const SizedBox(height: QurafySpacing.space4),
            Center(
              child: QfButton(
                label: 'Cek Lagi',
                size: QfButtonSize.sm,
                variant: QfButtonVariant.secondary,
                onPressed: () => context.read<FocusLockAppPickerBloc>().add(
                  const FocusLockAppPickerAuthRecheckRequested(),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Satu tombol izin beserta alasannya.
///
/// Alasan ditaruh di bawah tombol, bukan di dalam labelnya: label tetap berupa
/// aksi ("Aktifkan Akses Pakai"), sementara alasan menjawab pertanyaan yang
/// muncul justru saat user sudah berada di layar Pengaturan Android — layar
/// yang menampilkan peringatan sistem, bukan penjelasan Qurafy.
class _PermissionAction extends StatelessWidget {
  final String label;
  final String reason;
  final QfButtonVariant variant;
  final FocusLockPermissionSettings settings;

  const _PermissionAction({
    required this.label,
    required this.reason,
    required this.variant,
    required this.settings,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QfButton(
          label: label,
          size: QfButtonSize.lg,
          variant: variant,
          // Hasilnya sengaja tidak mengubah layar di sini: izin baru terbaca
          // saat app kembali ke depan atau lewat "Cek Lagi".
          onPressed: () => context.read<FocusLockAppPickerBloc>().add(
            FocusLockAppPickerPermissionSettingsRequested(settings),
          ),
        ),
        const SizedBox(height: QurafySpacing.space2),
        Padding(
          padding: const EdgeInsets.only(left: QurafySpacing.space1),
          child: Text(
            reason,
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 12.0,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}

class _SearchField extends StatelessWidget {
  final TextEditingController controller;

  const _SearchField({required this.controller});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
      borderSide: BorderSide(color: colors.edge, width: 1.0),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space4,
        QurafySpacing.space3,
        QurafySpacing.space4,
        QurafySpacing.space3,
      ),
      child: TextField(
        controller: controller,
        textInputAction: TextInputAction.search,
        onChanged: (query) => context.read<FocusLockAppPickerBloc>().add(
          FocusLockAppPickerQueryChanged(query),
        ),
        style: typography.body.copyWith(color: colors.ink, fontSize: 14.0),
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: colors.paper,
          hintText: 'Cari aplikasi',
          hintStyle: typography.body.copyWith(
            color: colors.faint,
            fontSize: 14.0,
          ),
          prefixIcon: Icon(LucideIcons.search, size: 18, color: colors.faint),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 40.0,
            minHeight: 40.0,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: QurafySpacing.space3,
            vertical: QurafySpacing.space2,
          ),
          border: border,
          enabledBorder: border,
          focusedBorder: border.copyWith(
            borderSide: BorderSide(
              color: colors.accent.withValues(alpha: 0.55),
              width: 2.0,
            ),
          ),
        ),
      ),
    );
  }
}

class _SaveError extends StatelessWidget {
  final String message;

  const _SaveError({required this.message});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space4,
        0,
        QurafySpacing.space4,
        QurafySpacing.space2,
      ),
      child: Row(
        children: [
          Icon(LucideIcons.info, color: colors.muted, size: 14),
          const SizedBox(width: QurafySpacing.space2),
          Expanded(
            child: Text(
              message,
              style: typography.caption.copyWith(
                color: colors.body,
                fontSize: 12.0,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AppList extends StatelessWidget {
  final FocusLockAppPickerReady state;

  const _AppList({required this.state});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final apps = state.visibleApps;

    if (apps.isEmpty) {
      return Center(
        child: Text(
          'Tidak ada aplikasi yang cocok.',
          style: typography.body.copyWith(color: colors.muted, fontSize: 13.0),
        ),
      );
    }

    return ListView.builder(
      padding: EdgeInsets.zero,
      itemCount: apps.length,
      itemBuilder: (context, index) {
        final app = apps[index];
        return _AppRow(
          app: app,
          isSelected: state.isSelected(app.packageName),
          isLast: index == apps.length - 1,
        );
      },
    );
  }
}

/// Satu baris aplikasi: ikon, nama, dan tanda centang kecil saat terpilih.
///
/// Baris terpilih ditandai perubahan warna saja, tanpa centang besar yang
/// mendominasi daftar — sama seperti kartu jadwal di layar lain.
class _AppRow extends StatelessWidget {
  final FocusLockApp app;
  final bool isSelected;
  final bool isLast;

  const _AppRow({
    required this.app,
    required this.isSelected,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return InkWell(
      onTap: () => context.read<FocusLockAppPickerBloc>().add(
        FocusLockAppPickerToggled(app.packageName),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space4,
          vertical: QurafySpacing.space3,
        ),
        decoration: BoxDecoration(
          color: isSelected ? colors.accentSoft : colors.paper,
          border: isLast
              ? null
              : Border(bottom: BorderSide(color: colors.edgeSoft, width: 1.0)),
        ),
        child: Row(
          children: [
            _AppIcon(app: app),
            const SizedBox(width: QurafySpacing.space3),
            Expanded(
              child: Text(
                app.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.body.copyWith(
                  color: colors.ink,
                  fontSize: 14.0,
                ),
              ),
            ),
            if (isSelected) ...[
              const SizedBox(width: QurafySpacing.space2),
              Icon(LucideIcons.check, color: colors.accent, size: 18),
            ],
          ],
        ),
      ),
    );
  }
}

class _AppIcon extends StatelessWidget {
  final FocusLockApp app;

  const _AppIcon({required this.app});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final encoded = app.iconPngBase64;

    return SizedBox(
      width: 28.0,
      height: 28.0,
      child: encoded == null || encoded.isEmpty
          ? _fallback(colors.faint)
          : Image.memory(
              base64Decode(encoded),
              width: 28.0,
              height: 28.0,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => _fallback(colors.faint),
            ),
    );
  }

  /// Ikon bisa gagal dibaca native, dan base64 dari native juga bisa rusak.
  /// Dua-duanya berakhir di ikon netral, bukan baris yang hilang.
  Widget _fallback(Color color) =>
      Icon(LucideIcons.square, color: color, size: 20);
}

class _SaveBar extends StatelessWidget {
  final FocusLockAppPickerReady state;

  const _SaveBar({required this.state});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space4,
        QurafySpacing.space3,
        QurafySpacing.space4,
        QurafySpacing.space4,
      ),
      decoration: BoxDecoration(
        color: colors.paper,
        border: Border(top: BorderSide(color: colors.edgeSoft, width: 1.0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _countCopy(state),
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 12.0,
            ),
          ),
          const SizedBox(height: QurafySpacing.space2),
          QfButton(
            label: state.isSaving ? 'Menyimpan...' : 'Simpan Pilihan',
            size: QfButtonSize.lg,
            variant: QfButtonVariant.primary,
            onPressed: state.isSaving
                ? null
                : () => context.read<FocusLockAppPickerBloc>().add(
                    const FocusLockAppPickerSaveRequested(),
                  ),
          ),
        ],
      ),
    );
  }

  String _countCopy(FocusLockAppPickerReady state) {
    if (state.selectedCount == 0) return 'Belum ada aplikasi yang dipilih.';
    return '${state.selectedCount} aplikasi akan dikunci saat sesi baca.';
  }
}
