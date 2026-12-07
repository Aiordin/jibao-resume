import 'package:flutter/material.dart';

import 'app.dart';
import 'services/storage_service.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final AppState state = AppState(StorageService());
  await state.load();
  runApp(MaobuResumeApp(state: state));
}
