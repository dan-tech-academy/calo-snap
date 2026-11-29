import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

class MealPhotoOutbox {
  MealPhotoOutbox({Future<Directory> Function()? supportDirectory})
    : _supportDirectory = supportDirectory ?? getApplicationSupportDirectory;

  final Future<Directory> Function() _supportDirectory;

  Future<File> _file(
    String owner,
    String day,
    String id,
    String mimeType,
  ) async {
    if (!RegExp(r'^[0-9]{4}-[0-9]{2}-[0-9]{2}$').hasMatch(day) ||
        !RegExp(r'^[0-9]+$').hasMatch(id) ||
        !RegExp(r'^image/(jpeg|png|webp|heic|heif)$').hasMatch(mimeType)) {
      throw const FormatException('Invalid pending meal photo');
    }
    final root = await _supportDirectory();
    final ownerDirectory = base64Url.encode(utf8.encode(owner));
    return File.fromUri(
      root.uri.resolve(
        'meal-photos/$ownerDirectory/$day/$id.${mimeType.substring(6)}',
      ),
    );
  }

  Future<void> stage(
    String owner,
    String day,
    String id,
    String mimeType,
    Uint8List bytes,
  ) async {
    final file = await _file(owner, day, id, mimeType);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes, flush: true);
  }

  Future<Uint8List> read(
    String owner,
    String day,
    String id,
    String mimeType,
  ) async => (await _file(owner, day, id, mimeType)).readAsBytes();

  Future<void> discard(
    String owner,
    String day,
    String id,
    String mimeType,
  ) async {
    try {
      final file = await _file(owner, day, id, mimeType);
      await file.delete();
    } on PathNotFoundException {
      return;
    }
  }
}
