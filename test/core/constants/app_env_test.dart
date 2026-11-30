import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/constants/app_env.dart';

void main() {
  test('default web base URL memakai domain qurafy.site', () {
    expect(AppEnv.webBaseUrl, 'https://www.qurafy.site');
  });

  test('shortWebBaseUrl menurunkan domain pendek dari webBaseUrl', () {
    expect(AppEnv.shortWebBaseUrl, 'qurafy.site');
  });
}
