import 'package:flutter/services.dart';

/// One-to-one digit conversion preserves cursor and selection offsets.
class LatinDigitsInputFormatter extends TextInputFormatter {
  const LatinDigitsInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = String.fromCharCodes(
      newValue.text.runes.map((code) {
        if (code >= 0x0660 && code <= 0x0669) return code - 0x0660 + 0x30;
        if (code >= 0x06f0 && code <= 0x06f9) return code - 0x06f0 + 0x30;
        return code;
      }),
    );
    return newValue.copyWith(text: text);
  }
}
