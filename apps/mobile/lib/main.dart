import 'package:flutter/material.dart';
import 'package:monoon/app/app.dart';
import 'package:monoon/core/platform/orientation.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await lockToPortrait();
  runApp(const MonoonApp());
}
