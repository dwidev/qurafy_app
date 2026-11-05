import 'entities/habit.dart';

/// Template habit bawaan Qurafy, dikelompokkan per kategori agar mudah dipilih.
/// Ini copy sementara, nantinya bisa dipindah ke server seperti `featureItems`
/// pada katalog langganan.
///
/// [iconKey] merujuk ikon Lucide (tanpa prefiks) yang dipetakan di presentation
/// lewat `HabitIcon.of()`. Domain tidak import Flutter, jadi kuncinya string.
class HabitTemplates {
  HabitTemplates._();

  static const prayers = <HabitTemplate>[
    HabitTemplate(
      title: 'Sholat Subuh',
      iconKey: 'sunrise',
      category: HabitCategory.prayer,
      scheduleLabel: '04:30',
    ),
    HabitTemplate(
      title: 'Sholat Dzuhur',
      iconKey: 'sun',
      category: HabitCategory.prayer,
      scheduleLabel: '12:00',
    ),
    HabitTemplate(
      title: 'Sholat Ashar',
      iconKey: 'cloudSun',
      category: HabitCategory.prayer,
      scheduleLabel: '15:15',
    ),
    HabitTemplate(
      title: 'Sholat Maghrib',
      iconKey: 'sunset',
      category: HabitCategory.prayer,
      scheduleLabel: '17:45',
    ),
    HabitTemplate(
      title: 'Sholat Isya',
      iconKey: 'moon',
      category: HabitCategory.prayer,
      scheduleLabel: '19:00',
    ),
  ];

  static const ibadah = <HabitTemplate>[
    HabitTemplate(
      title: 'Tilawah Al-Qur\'an',
      iconKey: 'bookOpen',
      category: HabitCategory.quran,
      mode: HabitMode.increment,
      scheduleLabel: 'Setelah Subuh',
      target: 5,
      targetUnit: 'halaman',
    ),
    HabitTemplate(
      title: 'Dzikir pagi & petang',
      iconKey: 'heart',
      category: HabitCategory.ibadah,
      scheduleLabel: 'Pagi & petang',
    ),
    HabitTemplate(
      title: 'Sholat Dhuha',
      iconKey: 'sun',
      category: HabitCategory.ibadah,
      scheduleLabel: '08:00',
    ),
    HabitTemplate(
      title: 'Sholat Tahajud',
      iconKey: 'star',
      category: HabitCategory.ibadah,
      scheduleLabel: 'Sepertiga malam',
    ),
    HabitTemplate(
      title: 'Sedekah harian',
      iconKey: 'handHeart',
      category: HabitCategory.ibadah,
      scheduleLabel: 'Kapan saja',
    ),
  ];

  static const selfCare = <HabitTemplate>[
    HabitTemplate(
      title: 'Olahraga 30 menit',
      iconKey: 'activity',
      category: HabitCategory.selfCare,
      mode: HabitMode.increment,
      scheduleLabel: 'Sore',
      target: 30,
      targetUnit: 'menit',
    ),
    HabitTemplate(
      title: 'Minum air putih',
      iconKey: 'droplet',
      category: HabitCategory.selfCare,
      mode: HabitMode.increment,
      scheduleLabel: 'Sepanjang hari',
      target: 8,
      targetUnit: 'gelas',
    ),
    HabitTemplate(
      title: 'Tidur sebelum jam 10',
      iconKey: 'bed',
      category: HabitCategory.selfCare,
      scheduleLabel: '22:00',
    ),
    HabitTemplate(
      title: 'Membaca buku',
      iconKey: 'book',
      category: HabitCategory.learning,
      mode: HabitMode.increment,
      scheduleLabel: 'Malam',
      target: 10,
      targetUnit: 'halaman',
    ),
  ];
}
