import 'station.dart';

class SavedTrip {
  final String id;
  final String name;
  final Station fromStation;
  final Station toStation;
  final DateTime createdAt;
  final bool notificationsEnabled;
  final int? notificationMinutes;

  const SavedTrip({
    required this.id,
    required this.name,
    required this.fromStation,
    required this.toStation,
    required this.createdAt,
    this.notificationsEnabled = false,
    this.notificationMinutes,
  });

  factory SavedTrip.fromJson(Map<String, dynamic> json) {
    return SavedTrip(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      fromStation: Station.fromJson(json['from_station'] ?? {}),
      toStation: Station.fromJson(json['to_station'] ?? {}),
      createdAt: DateTime.parse(json['created_at']),
      notificationsEnabled: json['notifications_enabled'] ?? false,
      notificationMinutes: json['notification_minutes'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'from_station': fromStation.toJson(),
      'to_station': toStation.toJson(),
      'created_at': createdAt.toIso8601String(),
      'notifications_enabled': notificationsEnabled,
      'notification_minutes': notificationMinutes,
    };
  }

  SavedTrip copyWith({
    String? id,
    String? name,
    Station? fromStation,
    Station? toStation,
    DateTime? createdAt,
    bool? notificationsEnabled,
    int? notificationMinutes,
  }) {
    return SavedTrip(
      id: id ?? this.id,
      name: name ?? this.name,
      fromStation: fromStation ?? this.fromStation,
      toStation: toStation ?? this.toStation,
      createdAt: createdAt ?? this.createdAt,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      notificationMinutes: notificationMinutes ?? this.notificationMinutes,
    );
  }
}