import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Where export files go and import files come from.
abstract interface class TransferFiles {
  /// Saves [text] as [fileName] and opens the share sheet; returns the path.
  Future<String> share(String fileName, String text);

  /// The text of a file the user picked, or null when they cancelled.
  Future<String?> pick();
}

final class DeviceTransferFiles implements TransferFiles {
  const DeviceTransferFiles();

  @override
  Future<String> share(String fileName, String text) async {
    final directory = await getApplicationDocumentsDirectory();
    final path = '${directory.path}/$fileName';
    await File(path).writeAsString(text);
    await SharePlus.instance.share(ShareParams(files: [XFile(path)]));

    return path;
  }

  @override
  Future<String?> pick() async {
    // Any type: a converted file may come as .txt, and some file managers
    // grey out .json under a custom filter.
    final result = await FilePicker.pickFiles(withData: true);
    final file = result?.files.singleOrNull;
    if (file == null) {
      return null;
    }
    final bytes = file.bytes;
    if (bytes != null) {
      return utf8.decode(bytes);
    }

    return file.path == null ? null : File(file.path!).readAsString();
  }
}

/// `cat_calories_workouts_2026-11-29_20-00-00.json`.
String transferFileName(String scopeName, DateTime now) =>
    'cat_calories_${scopeName}_'
    '${DateFormat('yyyy-MM-dd_HH-mm-ss').format(now)}.json';
