import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Adds what Flutter can't know about to the list of licences in settings: the
/// app itself, its font, and the libraries used on the Android side.
void registerLicenses() => LicenseRegistry.addLicense(() async* {
  for (final (names, asset) in const [
    (['Rejoy', 'NewPipeExtractor'], 'LICENSE'),
    (['Android libraries'], 'assets/licenses/android_libraries.txt'),
    (['Schibsted Grotesk'], 'assets/fonts/OFL.txt'),
  ]) {
    yield LicenseEntryWithLineBreaks(names, await rootBundle.loadString(asset));
  }
});
