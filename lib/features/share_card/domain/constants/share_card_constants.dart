import 'package:qurafy_app/core/constants/app_env.dart';

/// Label domain pada kartu bagikan. Murni teks UI — bukan base URL.
final kShareCardDomainLabel = AppEnv.webBaseUrl;

/// Penutup semua teks bagikan: garis pemisah, ajakan unduh, dan alamat web.
final String kShareCardFooter =
    '──────────────────────\n'
    'Khatam lebih mudah dan menyenangkan bersama Qurafy.\n'
    'Aplikasi Muslim lengkap: Qur\'an, jadwal bacaan, dan pengingat dalam '
    'satu tempat.\n'
    'Unduh di $kShareCardDomainLabel';
