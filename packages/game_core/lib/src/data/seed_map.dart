import '../domain/enums.dart';
import '../domain/map.dart';

class SeedMap {
  static const board = BoardState(
    cities: [
      City(
        id: 'birmingham',
        name: 'Birmingham',
        position: BoardPoint(x: 0.50, y: 0.52),
        slots: [
          IndustrySlot(
            id: 'birmingham-slot-1',
            allowedIndustries: [
              IndustryType.manufacturer,
              IndustryType.ironWorks
            ],
          ),
          IndustrySlot(
            id: 'birmingham-slot-2',
            allowedIndustries: [IndustryType.brewery, IndustryType.cottonMill],
          ),
        ],
      ),
      City(
        id: 'wolverhampton',
        name: 'Wolverhampton',
        position: BoardPoint(x: 0.30, y: 0.34),
        slots: [
          IndustrySlot(
            id: 'wolverhampton-slot-1',
            allowedIndustries: [IndustryType.coalMine, IndustryType.ironWorks],
          ),
        ],
      ),
      City(
        id: 'coventry',
        name: 'Coventry',
        position: BoardPoint(x: 0.70, y: 0.70),
        slots: [
          IndustrySlot(
            id: 'coventry-slot-1',
            allowedIndustries: [
              IndustryType.manufacturer,
              IndustryType.pottery
            ],
          ),
        ],
      ),
    ],
    links: [
      BoardLink(
        id: 'birmingham-wolverhampton',
        fromCityId: 'birmingham',
        toCityId: 'wolverhampton',
      ),
      BoardLink(
        id: 'birmingham-coventry',
        fromCityId: 'birmingham',
        toCityId: 'coventry',
      ),
    ],
  );
}
