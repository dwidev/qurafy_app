import 'package:shared_preferences/shared_preferences.dart';

import '../../../constants/storage_keys.dart';

/// Penanda perangkat untuk panduan gestur mushaf.
///
/// Disimpan di `SharedPreferences`, bukan di server: panduan ini sifatnya
/// sekali lihat per perangkat dan dipakai bersama oleh reader mushaf biasa
/// serta sesi khatam.
class MushafTutorialPrefs {
  MushafTutorialPrefs._();

  static Future<bool> shouldShow() async {
    final prefs = await SharedPreferences.getInstance();
    return !(prefs.getBool(StorageKeys.mushafGestureTutorialSeen) ?? false);
  }

  static Future<void> markSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(StorageKeys.mushafGestureTutorialSeen, true);
  }
}
