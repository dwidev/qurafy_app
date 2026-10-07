import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/group_gone.dart';

void main() {
  group('isGroupGoneCode', () {
    test('kode grup-hilang dikenali', () {
      expect(isGroupGoneCode('GROUP_NOT_FOUND'), isTrue);
      expect(isGroupGoneCode('GROUP_NOT_MEMBER'), isTrue);
      expect(isGroupGoneCode('NOT_GROUP_PARTICIPANT'), isTrue);
    });

    test('kode lain → false', () {
      expect(isGroupGoneCode('NETWORK_ERROR'), isFalse);
      expect(isGroupGoneCode('GROUP_FULL'), isFalse);
      expect(isGroupGoneCode('INVITE_CODE_NOT_FOUND'), isFalse);
    });

    test('null → false', () {
      expect(isGroupGoneCode(null), isFalse);
    });
  });
}
