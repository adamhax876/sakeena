import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sakeena/core/constants/app_version.dart';

void main() {
  test('the version shown in the app matches pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match = RegExp(r'^version:\s*(\S+)', multiLine: true).firstMatch(pubspec);
    expect(match, isNotNull, reason: 'pubspec.yaml has no version: line');

    final declared = match!.group(1)!.split('+');
    expect(kAppVersion, declared.first,
        reason: 'run tool/gen_version.py after changing the version in pubspec.yaml');
    expect(kAppBuildNumber.toString(), declared.length > 1 ? declared[1] : '0',
        reason: 'run tool/gen_version.py after changing the version in pubspec.yaml');
  });
}
