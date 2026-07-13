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
          },
          {
            'id': 'birmingham-coventry',
            'fromCityId': 'birmingham',
            'toCityId': 'coventry',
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
              },
              {
                'id': 'birmingham-slot-2',
                'allowedIndustries': [
                  IndustryType.brewery,
                  IndustryType.cottonMill,
                ],
                'occupyingPlayerId': null,
                'industryType': null,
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
              },
            ],
          },
        ),
      ],
    );
  }
}
