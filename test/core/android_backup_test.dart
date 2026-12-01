// Access tokens must never leave the phone in an Android backup or a
// phone-to-phone transfer. Progress and settings still back up as normal.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const secureFiles = ['FlutterSecureStorage.xml', 'FlutterSecureKeyStorage.xml'];

void main() {
  final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();

  test('the app names its backup rules', () {
    expect(manifest, contains('android:fullBackupContent="@xml/backup_rules"'));
    expect(manifest, contains('android:dataExtractionRules="@xml/data_extraction_rules"'));
  });

  test('older Androids leave the token store out of backups', () {
    final rules = File('android/app/src/main/res/xml/backup_rules.xml').readAsStringSync();
    for (final f in secureFiles) {
      expect(rules, contains('<exclude domain="sharedpref" path="$f"'), reason: f);
    }
  });

  test('Android 12 and later leave it out of cloud backups and device transfers', () {
    final rules = File('android/app/src/main/res/xml/data_extraction_rules.xml').readAsStringSync();
    final cloud = RegExp(r'<cloud-backup>(.*?)</cloud-backup>', dotAll: true).firstMatch(rules)?[1] ?? '';
    final transfer = RegExp(r'<device-transfer>(.*?)</device-transfer>', dotAll: true).firstMatch(rules)?[1] ?? '';
    for (final f in secureFiles) {
      expect(cloud, contains('<exclude domain="sharedpref" path="$f"'), reason: 'cloud $f');
      expect(transfer, contains('<exclude domain="sharedpref" path="$f"'), reason: 'transfer $f');
    }
  });
}
