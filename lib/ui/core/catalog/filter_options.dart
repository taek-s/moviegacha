class LabeledCode {
  const LabeledCode(this.code, this.label);

  final String code;
  final String label;
}

const List<LabeledCode> originCountries = <LabeledCode>[
  LabeledCode('KR', '한국'),
  LabeledCode('US', '미국'),
  LabeledCode('JP', '일본'),
  LabeledCode('GB', '영국'),
  LabeledCode('FR', '프랑스'),
  LabeledCode('DE', '독일'),
  LabeledCode('IT', '이탈리아'),
  LabeledCode('ES', '스페인'),
  LabeledCode('CN', '중국'),
  LabeledCode('HK', '홍콩'),
  LabeledCode('TW', '대만'),
  LabeledCode('IN', '인도'),
  LabeledCode('TH', '태국'),
  LabeledCode('CA', '캐나다'),
  LabeledCode('AU', '호주'),
  LabeledCode('SE', '스웨덴'),
  LabeledCode('BR', '브라질'),
  LabeledCode('MX', '멕시코'),
];

const List<LabeledCode> originalLanguages = <LabeledCode>[
  LabeledCode('ko', '한국어'),
  LabeledCode('en', '영어'),
  LabeledCode('ja', '일본어'),
  LabeledCode('zh', '중국어'),
  LabeledCode('fr', '프랑스어'),
  LabeledCode('de', '독일어'),
  LabeledCode('es', '스페인어'),
  LabeledCode('it', '이탈리아어'),
  LabeledCode('hi', '힌디어'),
  LabeledCode('th', '태국어'),
  LabeledCode('pt', '포르투갈어'),
  LabeledCode('sv', '스웨덴어'),
  LabeledCode('ru', '러시아어'),
];

const int minSelectableYear = 1960;

int maxSelectableYear() {
  final now = DateTime.now().year;
  return now < 2026 ? 2026 : now;
}

String labelFor(List<LabeledCode> options, String? code) {
  if (code == null || code.isEmpty) {
    return '';
  }
  for (final option in options) {
    if (option.code == code) {
      return option.label;
    }
  }
  return code;
}

String formatRuntime(int? minutes) {
  if (minutes == null || minutes <= 0) {
    return '상영 시간 정보 없음';
  }
  final hours = minutes ~/ 60;
  final remain = minutes % 60;
  if (hours == 0) {
    return '$remain분';
  }
  if (remain == 0) {
    return '$hours시간';
  }
  return '$hours시간 $remain분';
}
