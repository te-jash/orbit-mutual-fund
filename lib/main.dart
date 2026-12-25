import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit_mutual_fund/app/app.dart';
import 'package:orbit_mutual_fund/app/bootstrap.dart';

/// Application entry point for the Orbit Mutual Fund investment tracker.
///
/// Ensures Flutter bindings are initialized, locks orientation to portrait
/// (`COM-05`), bootstraps encrypted local persistence and dependency injection,
/// and mounts [OrbitMutualFundApp].
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // COM-05: Portrait orientation is mandatory.
  await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
]);

await bootstrapDependencies();

runApp(const OrbitMutualFundApp());
}
