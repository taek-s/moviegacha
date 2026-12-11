import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 이미 본 영화 아카이브 저장 위치(앱 문서 폴더)
  await Hive.initFlutter();
  // 화면 전체를 쓰는 edge-to-edge. 시스템 바 밑은 각 화면이 bottomSafeInset으로 비웁니다.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(const ProviderScope(child: MovieGachaApp()));
}
