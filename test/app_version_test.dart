import 'dart:io';

import 'package:test/test.dart';
import 'package:vierordt/app_version.dart';

void main() {
  test('kAppVersion coincide con la versión de pubspec.yaml', () {
    final m = RegExp(r'^version:\s*([0-9.]+)', multiLine: true)
        .firstMatch(File('pubspec.yaml').readAsStringSync());
    expect(kAppVersion, m!.group(1));
  });
}
