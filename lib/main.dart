import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 이미 본 영화 아카이브 저장 위치(앱 문서 폴더)
  await Hive.initFlutter();
  runApp(const ProviderScope(child: MovieGachaApp()));
}
