/// Build-time configuration shared by the RYAN TAXI and RYAN DRIVE apps.
///
/// GitHub Actions sets RYAN_APP_MODE to `passenger` or `driver` for the
/// dedicated APKs. `combined` remains the legacy development default.
const String ryanAppMode = String.fromEnvironment(
  'RYAN_APP_MODE',
  defaultValue: 'combined',
);

bool get isRyanDriveBuild => ryanAppMode == 'driver';
bool get isRyanTaxiPassengerBuild => ryanAppMode == 'passenger';
bool get isRyanCombinedBuild => ryanAppMode == 'combined';
