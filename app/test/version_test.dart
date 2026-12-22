import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:offgrid/version.dart';

void main() {
  test('angezeigte version ist die aus pubspec.yaml', () {
    final m = RegExp(r'^version: ([\d.]+)', multiLine: true).firstMatch(File('pubspec.yaml').readAsStringSync());
    expect(appVersion, m!.group(1));
  });
}
