import 'dart:io';

import 'package:flutter/services.dart';

/// 위젯 테스트에서 번들 Pretendard를 불러옵니다(기본은 사각형 Ahem 글꼴).
Future<void> loadPretendard() async {
  final loader = FontLoader('Pretendard');
  for (final weight in <String>['Regular', 'Medium', 'SemiBold', 'Bold']) {
    loader.addFont(rootBundle.load('assets/fonts/Pretendard-$weight.otf'));
  }
  await loader.load();
}

/// Flutter SDK의 MaterialIcons 글꼴을 불러옵니다(스크린샷에서 아이콘이 네모로 보이지 않게).
/// [sdkRoot]를 못 찾으면 조용히 건너뜁니다.
Future<void> loadMaterialIcons({String sdkRoot = '/workspace/tools/flutter'}) async {
  final file = File('$sdkRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (!file.existsSync()) {
    return;
  }
  final loader = FontLoader('MaterialIcons')
    ..addFont(
      Future<ByteData>.value(ByteData.sublistView(Uint8List.fromList(file.readAsBytesSync()))),
    );
  await loader.load();
}
