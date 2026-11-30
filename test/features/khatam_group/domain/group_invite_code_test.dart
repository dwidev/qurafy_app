import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/group_invite_code.dart';

void main() {
  group('extractInviteCode', () {
    test('kode telanjang dikembalikan apa adanya', () {
      expect(extractInviteCode('A2B3C4'), 'A2B3C4');
    });

    test('huruf kecil dipaksa huruf besar', () {
      expect(extractInviteCode('a2b3c4'), 'A2B3C4');
    });

    test('spasi di tepi dipangkas', () {
      expect(extractInviteCode('  A2B3C4  '), 'A2B3C4');
    });

    test('kode tersemat di URL (param code=) diambil', () {
      expect(
        extractInviteCode('https://qurafy.site/join?code=A2B3C4'),
        'A2B3C4',
      );
    });

    test('deep-link dengan param code di akhir path diambil', () {
      expect(extractInviteCode('qurafy://join/code=A2B3C4'), 'A2B3C4');
    });

    test('param code bukan kode sah → null (tak menebak di tempat lain)', () {
      expect(extractInviteCode('https://qurafy.site/join?code=IO01IO'), isNull);
    });

    test('kode di path URL (inviteLink server) diambil', () {
      // Bentuk `inviteLink` dari server (§3.20.7): kode ada di path, bukan query.
      expect(extractInviteCode('https://qurafy.site/join/A2B3C4'), 'A2B3C4');
    });

    test('path /join/ dengan kode tak sah → null', () {
      expect(extractInviteCode('https://qurafy.site/join/IO01IO'), isNull);
      expect(extractInviteCode('https://qurafy.site/join/XX'), isNull);
    });

    test('teks biasa → null (tak salah dibaca sebagai kode)', () {
      // 'HALAMAN BIASA' memuat huruf alfabet berurutan ≥6, tapi sebelumnya
      // salah terbaca 'HALAMA'. Dengan aturan ketat, hasilnya null.
      expect(extractInviteCode('halaman biasa tanpa kode'), isNull);
      expect(extractInviteCode('HELLO WORLD'), isNull);
    });

    test('karakter di luar alfabet → null', () {
      expect(extractInviteCode('IO01IO'), isNull);
    });

    test('kode salah panjang → null', () {
      expect(extractInviteCode('A2B3C'), isNull);
      expect(extractInviteCode('A2B3C45'), isNull);
    });

    test('null & kosong → null', () {
      expect(extractInviteCode(null), isNull);
      expect(extractInviteCode(''), isNull);
      expect(extractInviteCode('   '), isNull);
    });

    test('panjang kode = 6', () {
      expect(kInviteCodeLength, 6);
    });
  });

  group('sanitizeInviteCodeInput', () {
    test('buang karakter di luar alfabet & paksa huruf besar', () {
      expect(sanitizeInviteCodeInput('a2b-3c4!'), 'A2B3C4');
    });

    test('tak memotong panjang (batas diatur formatter)', () {
      expect(sanitizeInviteCodeInput('a2b3c4d5'), 'A2B3C4D5');
    });

    test('string kosong tetap kosong', () {
      expect(sanitizeInviteCodeInput(''), '');
    });
  });
}
