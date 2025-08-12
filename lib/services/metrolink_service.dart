import 'package:http/http.dart' as http;
import '../models/station.dart';
import '../models/trip.dart';

class MetrolinkService {
  static const String _baseUrl = 'https://metrolink-gtfsrt.gbsdigital.us';
  // static const String _staticGtfsUrl = 'https://metrolinktrains.com/globalassets/about/gtfs/gtfs.zip';
  // static const String _alertsUrl = 'https://cdn.simplifytransit.com/metrolink/alerts/service-alerts.pb';
  
  final String? _apiKey;
  
  MetrolinkService({String? apiKey}) : _apiKey = apiKey;

  Map<String, String> get _headers {
    final headers = <String, String>{
      'Content-Type': 'application/json',
    };
    
    if (_apiKey != null) {
      headers['X-Api-Key'] = _apiKey;
    }
    
    return headers;
  }

  // Sample Metrolink stations for development
  static const List<Station> _sampleStations = [
    Station(
      id: 'LAUS',
      name: 'Los Angeles Union Station',
      code: 'LAUS',
      latitude: 34.055691,
      longitude: -118.234944,
      lines: ['Antelope Valley', 'Orange County', 'Riverside', 'San Bernardino', 'Ventura County'],
    ),
    Station(
      id: 'PENN',
      name: 'Burbank Airport - South',
      code: 'PENN',
      latitude: 34.180556,
      longitude: -118.329444,
      lines: ['Antelope Valley', 'Ventura County'],
    ),
    Station(
      id: 'ANAH',
      name: 'Anaheim',
      code: 'ANAH',
      latitude: 33.834722,
      longitude: -117.901111,
      lines: ['Orange County'],
    ),
    Station(
      id: 'SANT',
      name: 'Santa Ana',
      code: 'SANT',
      latitude: 33.751389,
      longitude: -117.855556,
      lines: ['Orange County', 'Inland Empire-Orange County'],
    ),
    Station(
      id: 'RIVE',
      name: 'Riverside',
      code: 'RIVE',
      latitude: 33.978889,
      longitude: -117.374722,
      lines: ['Riverside'],
    ),
  ];

  Future<List<Station>> getAllStations() async {
    // For now, return sample data. In production, this would parse GTFS static data
    // TODO: Implement GTFS static data parsing
    return _sampleStations;
  }

  Future<List<Trip>> getTrips(Station from, Station to, {DateTime? dateTime}) async {
    // This would integrate with real Metrolink API
    // For now, return sample data
    final requestTime = dateTime ?? DateTime.now();
    
    return _generateSampleTrips(from, to, requestTime);
  }

  Future<List<Trip>> getRealTimeUpdates(List<String> tripIds) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/feed/gtfsrt-trips'),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        // This would parse Protocol Buffer format
        // For now, return empty list
        return [];
      } else {
        throw Exception('Failed to fetch real-time data: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching real-time updates: $e');
    }
  }

  List<Trip> _generateSampleTrips(Station from, Station to, DateTime requestTime) {
    final trips = <Trip>[];
    final now = requestTime;
    
    for (int i = 0; i < 6; i++) {
      final departureTime = now.add(Duration(minutes: 7 + (i * 20)));
      final arrivalTime = departureTime.add(Duration(minutes: 51 + (i * 2)));
      
      trips.add(Trip(
        id: 'trip_${from.code}_${to.code}_$i',
        routeId: 'OC_LINE',
        routeName: 'Orange County Line',
        routeColor: '#F57C00',
        fromStation: from,
        toStation: to,
        scheduledDeparture: departureTime,
        scheduledArrival: arrivalTime,
        actualDeparture: i < 2 ? departureTime.add(Duration(minutes: i * 3)) : null,
        duration: arrivalTime.difference(departureTime),
        track: 'Track 1',
        status: i == 0 ? TripStatus.delayed : (i == 1 ? TripStatus.onTime : TripStatus.onTime),
        headsign: to.name,
        isPeakHours: _isPeakHours(departureTime),
      ));
    }
    
    return trips;
  }

  bool _isPeakHours(DateTime time) {
    final hour = time.hour;
    final dayOfWeek = time.weekday;
    
    // Weekdays only
    if (dayOfWeek > 5) return false;
    
    // Morning peak: 6-9 AM, Evening peak: 4-7 PM
    return (hour >= 6 && hour < 9) || (hour >= 16 && hour < 19);
  }

  Future<List<Station>> searchStations(String query) async {
    final allStations = await getAllStations();
    return allStations
        .where((station) =>
            station.name.toLowerCase().contains(query.toLowerCase()) ||
            station.code.toLowerCase().contains(query.toLowerCase()))
        .toList();
  }
}