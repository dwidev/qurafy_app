import 'entities/habit.dart';

/// Template habit bawaan Qurafy, dikelompokkan per kategori agar mudah dipilih.
/// Ini copy sementara, nantinya bisa dipindah ke server seperti `featureItems`
/// pada katalog langganan.
///
/// [iconKey] merujuk ikon Lucide (tanpa prefiks) yang dipetakan di presentation
/// lewat `HabitIcon.of()`. Domain tidak import Flutter, jadi kuncinya string.
class HabitTemplates {
  HabitTemplates._();

  static const ibadah = <HabitTemplate>[
    HabitTemplate(
      title: 'Tilawah Al-Qur\'an',
      iconKey: 'bookOpen',
      category: HabitCategory.quran,
      scheduleLabel: 'Setelah Subuh',
    ),
    HabitTemplate(
      title: 'Dzikir pagi & petang',
      iconKey: 'heart',
      category: HabitCategory.worship,
      scheduleLabel: 'Pagi & petang',
    ),
    HabitTemplate(
      title: 'Sholat Dhuha',
      iconKey: 'sun',
      category: HabitCategory.worship,
      scheduleLabel: '08:00',
    ),
    HabitTemplate(
      title: 'Sholat Tahajud',
      iconKey: 'heart',
      category: HabitCategory.worship,
      scheduleLabel: 'Sepertiga malam',
    ),
    HabitTemplate(
      title: 'Sedekah harian',
      iconKey: 'handHeart',
      category: HabitCategory.worship,
      scheduleLabel: 'Kapan saja',
    ),
  ];

  static const selfCare = <HabitTemplate>[
    HabitTemplate(
      title: 'Olahraga 30 menit',
      iconKey: 'dumbbell',
      category: HabitCategory.exercise,
      scheduleLabel: 'Sore',
    ),
    HabitTemplate(
      title: 'Minum air putih',
      iconKey: 'droplet',
      category: HabitCategory.selfCare,
      scheduleLabel: 'Sepanjang hari',
    ),
    HabitTemplate(
      title: 'Tidur sebelum jam 10',
      iconKey: 'bed',
      category: HabitCategory.sleep,
      scheduleLabel: '22:00',
    ),
    HabitTemplate(
      title: 'Membaca buku',
      iconKey: 'book',
      category: HabitCategory.learning,
      scheduleLabel: 'Malam',
    ),
  ];
}
