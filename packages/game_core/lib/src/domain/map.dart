import 'enums.dart';

class BoardPoint {
  const BoardPoint({required this.x, required this.y});

  final double x;
  final double y;
}

class IndustrySlot {
  const IndustrySlot({
    required this.id,
    required this.allowedIndustries,
    this.occupyingPlayerId,
    this.industryType,
  });

  final String id;
  final List<IndustryType> allowedIndustries;
  final String? occupyingPlayerId;
  final IndustryType? industryType;

  bool get isEmpty => occupyingPlayerId == null;

  IndustrySlot copyWith({
    String? occupyingPlayerId,
    IndustryType? industryType,
  }) {
    return IndustrySlot(
      id: id,
      allowedIndustries: allowedIndustries,
      occupyingPlayerId: occupyingPlayerId ?? this.occupyingPlayerId,
      industryType: industryType ?? this.industryType,
    );
  }
}

class City {
  const City({
    required this.id,
    required this.name,
    required this.position,
    required this.slots,
  });

  final String id;
  final String name;
  final BoardPoint position;
  final List<IndustrySlot> slots;

  City copyWith({List<IndustrySlot>? slots}) {
    return City(
      id: id,
      name: name,
      position: position,
      slots: slots ?? this.slots,
    );
  }
}

class BoardLink {
  const BoardLink({
    required this.id,
    required this.fromCityId,
    required this.toCityId,
  });

  final String id;
  final String fromCityId;
  final String toCityId;
}

class BoardState {
  const BoardState({
    required this.cities,
    required this.links,
  });

  final List<City> cities;
  final List<BoardLink> links;

  City cityById(String cityId) {
    return cities.firstWhere((city) => city.id == cityId);
  }

  BoardState replaceCity(City updatedCity) {
    return BoardState(
      cities: [
        for (final city in cities)
          if (city.id == updatedCity.id) updatedCity else city,
      ],
      links: links,
    );
  }
}
