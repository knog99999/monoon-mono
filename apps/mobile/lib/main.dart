import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monoon/app/app.dart';
import 'package:monoon/app/di/app_overrides.dart';
import 'package:monoon/core/platform/orientation.dart';
import 'package:monoon/designsystem/icons/icon_license.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await lockToPortrait();
  registerIconLicense();
  await prepareDevices();
  runApp(ProviderScope(overrides: appOverrides, child: const MonoonApp()));
}
