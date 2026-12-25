import 'package:html/parser.dart' as html;
import 'package:retrofit/retrofit.dart';
import '../../utils/files/profile_image_url.dart';

typedef ApiRow = Map<String, dynamic>;

Object? apiBody(HttpResponse<dynamic> response) {
  if (response.response.statusCode != 200) {
    throw const FormatException('Unexpected response');
  }
  return response.data;
}

ApiRow row(Object? value) {
  if (value is! ApiRow) throw const FormatException('Expected an object');
  return value;
}

List<ApiRow> rows(Object? value) {
  if (value is! List) throw const FormatException('Expected a list');
  return value.map(row).toList(growable: false);
}

String stringField(Object? value, [String fallback = '']) =>
    value is String && value.trim().isNotEmpty ? value.trim() : fallback;

String requiredText(Object? value) {
  final text = stringField(value);
  if (text.isEmpty) throw const FormatException('Missing text');
  return text;
}

int positiveId(Object? value) {
  final id = int.tryParse('$value');
  if (id == null || id <= 0) throw const FormatException('Invalid id');
  return id;
}

String plainText(Object? raw) {
  final value = stringField(raw);
  if (value.isEmpty) return '';
  final doc = html.parseFragment(
    value.replaceAll(
      RegExp(r'<br\s*/?>|</(?:p|li|h[1-6]|div)>', caseSensitive: false),
      '\n',
    ),
  );
  for (final element in doc.querySelectorAll('script, style')) {
    element.remove();
  }
  return (doc.text ?? '').replaceAll(RegExp(r'\n\s*\n+'), '\n\n').trim();
}

Uri? apiImage(Object? path, String baseUrl) => profileImageUrl(
  stringField(path).replaceAll('\\', '/'),
  Uri.parse(baseUrl),
);

String countryFlag(String iso) => RegExp(r'^[A-Z]{2}$').hasMatch(iso)
    ? String.fromCharCodes(iso.codeUnits.map((c) => c + 127397))
    : '';
