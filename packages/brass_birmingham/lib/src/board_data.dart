import 'dart:math';

import 'package:game_core/game_core.dart';

import 'industry_type.dart';

/// Static seed data for the initial three-city map, expressed as a
/// generic [Zone] so `game_core` never needs to know what a "city" is.
///
/// City attribute schema:
///   [ZoneEntity.id] = city id (e.g. `'birmingham'`).
///   [ZoneEntity.attributes]:
///     - `'name'`: `String` display name.
///     - `'x'`, `'y'`: `double` normalized board position (0.0-1.0).
///     - `'slots'`: `List<Map<String, Object?>>`, one per industry slot,
///       each with keys:
///         - `'id'`: `String`.
///         - `'allowedIndustries'`: `List<IndustryType>`.
///         - `'occupyingPlayerId'`: `String?`.
///         - `'industryType'`: `IndustryType?`.
///         - `'sold'`: `bool`.
///
/// Links live on the `'map'` [Zone] itself, in
/// `attributes['links']` as a `List<Map<String, Object?>>` with keys
/// `'id'`, `'fromCityId'`, `'toCityId'`.
class BoardData {
  const BoardData._();

  static Zone seedMapZone() {
    return const Zone(
      id: 'map',
      attributes: {
        'links': [
          {
            'id': 'birmingham-wolverhampton',
            'fromCityId': 'birmingham',
            'toCityId': 'wolverhampton',
            'builtByPlayerId': null,
          },
          {
            'id': 'birmingham-coventry',
            'fromCityId': 'birmingham',
            'toCityId': 'coventry',
            'builtByPlayerId': null,
          },
        ],
      },
      entities: [
        ZoneEntity(
          id: 'birmingham',
          attributes: {
            'name': 'Birmingham',
            'x': 0.50,
            'y': 0.52,
            'slots': [
              {
                'id': 'birmingham-slot-1',
                'allowedIndustries': [
                  IndustryType.manufacturer,
                  IndustryType.ironWorks,
                ],
                'occupyingPlayerId': null,
                'industryType': null,
                'sold': false,
              },
              {
                'id': 'birmingham-slot-2',
                'allowedIndustries': [
                  IndustryType.brewery,
                  IndustryType.cottonMill,
                ],
                'occupyingPlayerId': null,
                'industryType': null,
                'sold': false,
              },
              {
                'id': 'birmingham-cotton',
                'allowedIndustries': [
                  IndustryType.cottonMill,
                ],
                'occupyingPlayerId': null,
                'industryType': null,
                'sold': false,
              },
              {
                'id': 'birmingham-coal',
                'allowedIndustries': [
                  IndustryType.coalMine,
                ],
                'occupyingPlayerId': null,
                'industryType': null,
                'sold': false,
              },
            ],
          },
        ),
        ZoneEntity(
          id: 'wolverhampton',
          attributes: {
            'name': 'Wolverhampton',
            'x': 0.30,
            'y': 0.34,
            'slots': [
              {
                'id': 'wolverhampton-slot-1',
                'allowedIndustries': [
                  IndustryType.coalMine,
                  IndustryType.ironWorks,
                ],
                'occupyingPlayerId': null,
                'industryType': null,
                'sold': false,
              },
            ],
          },
        ),
        ZoneEntity(
          id: 'coventry',
          attributes: {
            'name': 'Coventry',
            'x': 0.70,
            'y': 0.70,
            'slots': [
              {
                'id': 'coventry-slot-1',
                'allowedIndustries': [
                  IndustryType.manufacturer,
                  IndustryType.pottery,
                ],
                'occupyingPlayerId': null,
                'industryType': null,
                'sold': false,
              },
            ],
          },
        ),
      ],
    );
  }

  /// Deterministic 8-card starter deck (3 city, 4 single-industry, 1 wild),
  /// shuffled by [seed] so the same seed always produces the same draw
  /// order. Card-face content is intentionally minimal — this proves the
  /// draw/discard mechanism, not full Brass card data.
  static Zone seedDrawDeckZone({required int seed}) {
    final cards = [
      const ZoneEntity(
        id: 'city-birmingham',
        attributes: {'kind': 'city', 'cityId': 'birmingham'},
      ),
      const ZoneEntity(
        id: 'city-wolverhampton',
        attributes: {'kind': 'city', 'cityId': 'wolverhampton'},
      ),
      const ZoneEntity(
        id: 'city-coventry',
        attributes: {'kind': 'city', 'cityId': 'coventry'},
      ),
      const ZoneEntity(
        id: 'industry-cotton-mill',
        attributes: {
          'kind': 'industry',
          'industryTypes': [IndustryType.cottonMill],
        },
      ),
      const ZoneEntity(
        id: 'industry-brewery',
        attributes: {
          'kind': 'industry',
          'industryTypes': [IndustryType.brewery],
        },
      ),
      const ZoneEntity(
        id: 'industry-coal-mine',
        attributes: {
          'kind': 'industry',
          'industryTypes': [IndustryType.coalMine],
        },
      ),
      const ZoneEntity(
        id: 'industry-manufacturer-pottery',
        attributes: {
          'kind': 'industry',
          'industryTypes': [IndustryType.manufacturer, IndustryType.pottery],
        },
      ),
      const ZoneEntity(id: 'wild-card', attributes: {'kind': 'wild'}),
    ];

    final random = Random(seed);
    final shuffled = [...cards]..shuffle(random);

    return Zone(id: 'drawDeck', entities: shuffled, attributes: const {});
  }
}
