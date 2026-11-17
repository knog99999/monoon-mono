import 'package:flutter/material.dart';

import 'app.dart';
import 'platform/orientation.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await lockToPortrait();
  runApp(const MonoonApp());
}
