import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Make the bundled font licenses available through Flutter's license page.
void registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final family in ['Poppins', 'Inter']) {
      final license = await rootBundle.loadString(
        'assets/fonts/$family/OFL.txt',
      );
      yield LicenseEntryWithLineBreaks([family], license);
    }
  });
}
