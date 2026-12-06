import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';

abstract final class FileUtils {
  static const maxUploadSizeInBytes = 10 * 1024 * 1024;

  static Future<MultipartFile> toMultipart(PlatformFile file) async {
    final size = await file.length();
    if (size > maxUploadSizeInBytes) {
      throw const FormatException('File exceeds the 10 MB upload limit');
    }
    return MultipartFile.fromStream(
      file.readAsByteStream,
      size,
      filename: file.name,
    );
  }

  static void addField(FormData data, String key, Object? value) {
    final text = value?.toString().trim();
    if (text != null && text.isNotEmpty) data.fields.add(MapEntry(key, text));
  }
}
