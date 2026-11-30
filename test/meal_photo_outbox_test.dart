import 'dart:io';
import 'dart:typed_data';

import 'package:calosnap/meal_photo_outbox.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('staged photo survives reopening and is isolated by owner', () async {
    final directory = await Directory.systemTemp.createTemp('calosnap-outbox');
    addTearDown(() => directory.delete(recursive: true));
    MealPhotoOutbox open() =>
        MealPhotoOutbox(supportDirectory: () async => directory);
    final bytes = Uint8List.fromList([1, 2, 3, 4]);
    await open().stage('uid1', '2026-05-02', '12345', 'image/jpeg', bytes);
    final reopened = open();
    expect(
      await reopened.read('uid1', '2026-05-02', '12345', 'image/jpeg'),
      bytes,
    );
    await expectLater(
      reopened.read('uid2', '2026-05-02', '12345', 'image/jpeg'),
      throwsA(isA<FileSystemException>()),
    );
    await reopened.discard('uid1', '2026-05-02', '12345', 'image/jpeg');
    await expectLater(
      open().read('uid1', '2026-05-02', '12345', 'image/jpeg'),
      throwsA(isA<FileSystemException>()),
    );
  });
}
