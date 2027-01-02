import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../blocs/save_box/save_box_bloc.dart';

/// Only hand verified preview formats to a viewer. Share and Save are explicit
/// user exports and never send a storage URL or login token.
abstract final class SaveBoxFileActions {
  static bool canView(String type, Uint8List bytes) {
    final signature = switch (type) {
      'PDF' => [37, 80, 68, 70, 45],
      'JPEG' || 'JPG' => [255, 216, 255],
      'PNG' => [137, 80, 78, 71, 13, 10, 26, 10],
      _ => <int>[],
    };
    return signature.isNotEmpty &&
        bytes.length >= signature.length &&
        signature.asMap().entries.every(
          (entry) => bytes[entry.key] == entry.value,
        );
  }

  static Future<bool> run(
    SaveBoxFileReady ready,
    Rect origin,
    bool Function() current,
  ) async {
    if (!current()) return false;
    final file = ready.file;
    final bytes = ready.bytes;
    switch (ready.action) {
      case SaveBoxAction.download:
        await FilePicker.saveFile(fileName: file.name, bytes: bytes);
        return true;
      case SaveBoxAction.share:
        final result = await SharePlus.instance.share(
          ShareParams(
            files: [XFile.fromData(bytes, name: file.name)],
            fileNameOverrides: [file.name],
            sharePositionOrigin: origin,
          ),
        );
        return result.status != ShareResultStatus.unavailable;
      case SaveBoxAction.view:
        if (!canView(file.type, bytes)) return false;
        final dir = await getTemporaryDirectory();
        if (!current()) return false;
        final folder = await dir.createTemp('one11-vault-');
        try {
          final temp = await File(
            '${folder.path}/${file.name}',
          ).writeAsBytes(bytes);
          if (!current()) return false;
          return (await OpenFilex.open(temp.path)).type == ResultType.done;
        } finally {
          // Android opens the provider asynchronously, after startActivity.
          Timer(const Duration(minutes: 5), () => unawaited(_remove(folder)));
        }
    }
  }

  static Future<void> _remove(Directory folder) async {
    try {
      await folder.delete(recursive: true);
    } on FileSystemException {
      // The OS can evict temporary files while the app is in the background.
    }
  }
}
