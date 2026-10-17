import 'package:flutter/material.dart';

import '../surah/presentation/pages/surah_page.dart';

/// Shell untuk pengguna **tanpa login** (guest).
///
/// Guest hanya boleh membaca Al-Quran; seluruh fitur yang butuh identitas
/// (plan, bookmark, grup, analytics) diarahkan ke Login oleh `redirect` di
/// router. Shell ini sengaja minimal: daftar surah penuh — tanpa bottom bar
/// lima tab dan tanpa tombol "Masuk" (pintu login ada di `LoginPage`).
class GuestShell extends StatelessWidget {
  const GuestShell({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: SurahPage());
  }
}
