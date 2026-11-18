import 'package:flutter/material.dart';
import 'package:monoon/app/app.dart';
import 'package:monoon/core/platform/orientation.dart';
import 'package:monoon/designsystem/icons/icon_license.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await lockToPortrait();
  registerIconLicense();
  runApp(const MonoonApp());
}
