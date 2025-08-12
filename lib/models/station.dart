class Station {
  final String id;
  final String name;
  final String code;
  final double latitude;
  final double longitude;
  final List<String> lines;

  const Station({
    required this.id,
    required this.name,
    required this.code,
    required this.latitude,
    required this.longitude,
    required this.lines,
  });

  factory Station.fromJson(Map<String, dynamic> json) {
    return Station(
      id: json['stop_id'] ?? '',
      name: json['stop_name'] ?? '',
      code: json['stop_code'] ?? '',
      latitude: double.tryParse(json['stop_lat']?.toString() ?? '0') ?? 0.0,
      longitude: double.tryParse(json['stop_lon']?.toString() ?? '0') ?? 0.0,
      lines: (json['lines'] as List<dynamic>?)?.cast<String>() ?? [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'stop_id': id,
      'stop_name': name,
      'stop_code': code,
      'stop_lat': latitude.toString(),
      'stop_lon': longitude.toString(),
      'lines': lines,
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Station && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => name;
}