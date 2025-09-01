import 'station.dart';

enum TripStatus {
  scheduled,  // Static schedule data only, no real-time updates
  onTime,
  delayed,
  cancelled,
  boarding,
  departed,
}

class Trip {
  final String id;
  final String routeId;
  final String routeName;
  final String routeColor;
  final Station fromStation;
  final Station toStation;
  final DateTime scheduledDeparture;
  final DateTime scheduledArrival;
  final DateTime? actualDeparture;
  final DateTime? actualArrival;
  final Duration duration;
  final String track;
  final TripStatus status;
  final String? headsign;
  final bool isPeakHours;

  const Trip({
    required this.id,
    required this.routeId,
    required this.routeName,
    required this.routeColor,
    required this.fromStation,
    required this.toStation,
    required this.scheduledDeparture,
    required this.scheduledArrival,
    this.actualDeparture,
    this.actualArrival,
    required this.duration,
    required this.track,
    required this.status,
    this.headsign,
    required this.isPeakHours,
  });

  Duration? get delay {
    if (actualDeparture != null) {
      return actualDeparture!.difference(scheduledDeparture);
    }
    return null;
  }

  String get delayText {
    if (status == TripStatus.scheduled) {
      return 'Scheduled';
    }
    
    final delayDuration = delay;
    if (delayDuration == null) {
      return status == TripStatus.onTime ? 'On Time' : 'No Data';
    }
    
    if (delayDuration.isNegative) {
      return 'Early ${delayDuration.abs().inMinutes} min';
    } else if (delayDuration.inMinutes == 0) {
      return 'On Time';
    } else {
      return 'Delayed ${delayDuration.inMinutes} min';
    }
  }

  bool get isRealTimeAvailable => actualDeparture != null || actualArrival != null;

  factory Trip.fromJson(Map<String, dynamic> json) {
    return Trip(
      id: json['trip_id'] ?? '',
      routeId: json['route_id'] ?? '',
      routeName: json['route_name'] ?? '',
      routeColor: json['route_color'] ?? '#0066CC',
      fromStation: Station.fromJson(json['from_station'] ?? {}),
      toStation: Station.fromJson(json['to_station'] ?? {}),
      scheduledDeparture: DateTime.parse(json['scheduled_departure']),
      scheduledArrival: DateTime.parse(json['scheduled_arrival']),
      actualDeparture: json['actual_departure'] != null 
          ? DateTime.parse(json['actual_departure']) 
          : null,
      actualArrival: json['actual_arrival'] != null 
          ? DateTime.parse(json['actual_arrival']) 
          : null,
      duration: Duration(seconds: json['duration'] ?? 0),
      track: json['track'] ?? '',
      status: TripStatus.values.firstWhere(
        (status) => status.toString().split('.').last == json['status'],
        orElse: () => TripStatus.onTime,
      ),
      headsign: json['headsign'],
      isPeakHours: json['is_peak_hours'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'trip_id': id,
      'route_id': routeId,
      'route_name': routeName,
      'route_color': routeColor,
      'from_station': fromStation.toJson(),
      'to_station': toStation.toJson(),
      'scheduled_departure': scheduledDeparture.toIso8601String(),
      'scheduled_arrival': scheduledArrival.toIso8601String(),
      'actual_departure': actualDeparture?.toIso8601String(),
      'actual_arrival': actualArrival?.toIso8601String(),
      'duration': duration.inSeconds,
      'track': track,
      'status': status.toString().split('.').last,
      'headsign': headsign,
      'is_peak_hours': isPeakHours,
    };
  }
}