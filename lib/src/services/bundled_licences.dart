import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Licences of the open source libraries built into the native engine.
///
/// Flutter's licence page lists the Dart packages by itself and knows nothing
/// of these. The file is written by `tool/engine_licences.py`: one block per
/// licence text, with the names it applies to, a blank line, then the text.
const engineLicencesAsset = 'assets/licenses/engine.txt';

final _separator = '\n${'-' * 80}\n';

bool _registered = false;

void registerBundledLicences() {
  if (_registered) return;
  _registered = true;
  LicenseRegistry.addLicense(() async* {
    final all = await rootBundle.loadString(engineLicencesAsset);
    for (final block in all.split(_separator)) {
      final end = block.indexOf('\n\n');
      yield LicenseEntryWithLineBreaks(
        block.substring(0, end).split('\n'),
        block.substring(end + 2),
      );
    }
  });
}
