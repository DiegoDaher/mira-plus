/// Room format (`rooms.format`): sets the base price of its showtimes.
enum RoomFormat {
  standard('2D'),
  threeD('3D'),
  imax('IMAX');

  const RoomFormat(this.label);

  final String label;

  static RoomFormat fromApi(String? value) =>
      values.firstWhere((f) => f.label == value, orElse: () => RoomFormat.standard);
}

/// A room (sala). Capacity fields only come from GET /cinemas/:id.
class Room {
  const Room({
    required this.id,
    required this.name,
    required this.format,
    this.seatsCount,
    this.vipSeats,
    this.accessibleSeats,
  });

  final int id;
  final String name;
  final RoomFormat format;
  final int? seatsCount;
  final int? vipSeats;
  final int? accessibleSeats;

  factory Room.fromJson(Map<String, dynamic> json) => Room(
    id: (json['id'] as num).toInt(),
    name: json['name'] as String,
    format: RoomFormat.fromApi(json['format'] as String?),
    seatsCount: (json['seatsCount'] as num?)?.toInt(),
    vipSeats: (json['vipSeats'] as num?)?.toInt(),
    accessibleSeats: (json['accessibleSeats'] as num?)?.toInt(),
  );
}

/// A cinema (sucursal). Events embed it without rooms.
class Cinema {
  const Cinema({
    required this.id,
    required this.name,
    required this.slug,
    this.address,
    this.city,
    this.rooms = const [],
    this.roomsCount,
  });

  final int id;
  final String name;
  final String slug;
  final String? address;
  final String? city;
  final List<Room> rooms;
  final int? roomsCount;

  int get roomTotal => roomsCount ?? rooms.length;

  /// Distinct formats of its rooms, in enum order (2D, 3D, IMAX).
  List<RoomFormat> get formats =>
      RoomFormat.values.where((f) => rooms.any((r) => r.format == f)).toList();

  int get seatTotal => rooms.fold(0, (sum, r) => sum + (r.seatsCount ?? 0));

  factory Cinema.fromJson(Map<String, dynamic> json) => Cinema(
    id: (json['id'] as num).toInt(),
    name: json['name'] as String,
    slug: json['slug'] as String,
    address: json['address'] as String?,
    city: json['city'] as String?,
    rooms: (json['rooms'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>()
        .map(Room.fromJson)
        .toList(),
    roomsCount: (json['roomsCount'] as num?)?.toInt(),
  );
}
