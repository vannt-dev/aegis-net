import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Licences of the open source libraries built into the native engine.
///
/// Flutter's licence page lists the Dart packages by itself and knows nothing
/// of these. The file is written by `tool/engine_licences.py`: one block per
/// licence text, with the names it applies to, a blank line, then the text.
const engineLicencesAsset = 'assets/licenses/engine.txt';

/// Notice of the project the service domains were chosen from (see
/// service_block.dart), in the same form.
const serviceDomainsLicenceAsset = 'assets/licenses/service_domains.txt';

final _separator = '\n${'-' * 80}\n';

bool _registered = false;

void registerBundledLicences() {
  if (_registered) return;
  _registered = true;
  LicenseRegistry.addLicense(() async* {
    for (final asset in [engineLicencesAsset, serviceDomainsLicenceAsset]) {
      final all = await rootBundle.loadString(asset);
      for (final block in all.split(_separator)) {
        final end = block.indexOf('\n\n');
        yield LicenseEntryWithLineBreaks(
          block.substring(0, end).split('\n'),
          block.substring(end + 2),
        );
      }
    }
  });
}
