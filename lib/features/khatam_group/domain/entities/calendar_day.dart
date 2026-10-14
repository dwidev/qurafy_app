/// Utilitas hari kalender murni untuk aturan porsi Khatam Bareng.
///
/// Semua aturan "hari ini", "setelah hari ini", dan pengelompokan per hari
/// membandingkan **tanggal** saja, mengabaikan jam — kontrak mengikat porsi
/// pada `date` (tenggat 23:59:59 hari itu), bukan pada jam ([timeRange] hanya
/// perkiraan) — `docs/api-contract.md` §3.20.0.
library;

/// Memangkas [dateTime] ke tengah malam lokal — hanya tahun/bulan/hari.
DateTime dateOnly(DateTime dateTime) =>
    DateTime(dateTime.year, dateTime.month, dateTime.day);

/// Apakah [a] dan [b] jatuh pada hari kalender yang sama (abaikan jam).
bool isSameCalendarDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Selisih hari kalender [a] − [b] (positif bila [a] setelah [b]), abaikan jam.
int calendarDaysBetween(DateTime a, DateTime b) =>
    dateOnly(a).difference(dateOnly(b)).inDays;
