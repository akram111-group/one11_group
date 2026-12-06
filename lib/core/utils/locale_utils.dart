import 'package:flutter/services.dart';
import 'package:intl/intl.dart' as intl;

final class LocaleUtils {
  static TextDirection estimateTextDirection(String text) {
    return switch (intl.Bidi.estimateDirectionOfText(text)) {
      intl.TextDirection.RTL => TextDirection.rtl,
      _ => TextDirection.ltr,
    };
  }
}
