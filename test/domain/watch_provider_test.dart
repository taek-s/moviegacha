import 'package:flutter_test/flutter_test.dart';
import 'package:moviegacha/data/models/tmdb_parser.dart';
import 'package:moviegacha/domain/models/watch_provider.dart';

void main() {
  test('parses the KR provider list sorted by KR priority', () {
    final list = parseWatchProviderList(<String, dynamic>{
      'results': <Map<String, dynamic>>[
        <String, dynamic>{
          'provider_id': 1883,
          'provider_name': 'TVING',
          'logo_path': '/t.png',
          'display_priorities': <String, dynamic>{'KR': 29},
        },
        <String, dynamic>{
          'provider_id': 8,
          'provider_name': 'Netflix',
          'logo_path': '/n.png',
          'display_priorities': <String, dynamic>{'KR': 0},
        },
        <String, dynamic>{'provider_name': 'broken'},
      ],
    }, region: 'KR');
    expect(list.map((StreamingProvider p) => p.id), <int>[8, 1883]);
    expect(list.first.logoUrl, 'https://image.tmdb.org/t/p/w92/n.png');
  });

  test('main KR services come first in a fixed order, the rest by priority', () {
    const providers = <StreamingProvider>[
      StreamingProvider(id: 8, name: 'Netflix', displayPriority: 0),
      StreamingProvider(id: 119, name: 'Amazon Prime Video', displayPriority: 2),
      StreamingProvider(id: 100, name: 'GuideDoc', displayPriority: 8),
      StreamingProvider(id: 1883, name: 'TVING', displayPriority: 29),
      StreamingProvider(id: 11, name: 'MUBI', displayPriority: 30),
      StreamingProvider(id: 9999, name: 'Coupang Play', displayPriority: 40),
      StreamingProvider(id: 2791, name: 'JustWatch TV Beta', displayPriority: 5),
    ];
    final split = splitKrProviders(providers);
    expect(split.main.map((StreamingProvider p) => p.id), <int>[8, 1883, 9999, 119]);
    expect(split.others.map((StreamingProvider p) => p.id), <int>[2791, 100, 11]);
    expect(providerLabel(providers[3]), '티빙');
    expect(providerLabel(providers[4]), 'MUBI');
  });
}
