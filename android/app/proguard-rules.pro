# Keep rule tambahan untuk R8. Plugin Firebase, Gson (flutter_local_notifications
# v19+), dan AndroidX sudah membawa consumer rules masing-masing, jadi file ini
# sengaja hampir kosong: tambahkan aturan hanya kalau build release gagal karena
# kelas yang diakses lewat reflection.

# Stack trace Crashlytics tetap terbaca setelah R8.
-keepattributes SourceFile,LineNumberTable
-renamesourcefileattribute SourceFile
