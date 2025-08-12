import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models/station.dart';
import '../models/trip.dart';
import '../config/api_config.dart';
import 'gtfs_parser.dart';

class RealMetrolinkService {
  final GtfsParser _gtfsParser = GtfsParser();
  List<Station>? _cachedStations;

  Future<List<Station>> getAllStations() async {
    if (_cachedStations != null) {
      return _cachedStations!;
    }

    try {
      _cachedStations = await _gtfsParser.parseStaticStations();
      return _cachedStations!;
    } catch (e) {
      print('Error loading stations: $e');
      // Return empty list or throw exception
      return [];
    }
  }

  Future<List<Trip>> getTrips(Station from, Station to, {DateTime? dateTime}) async {
    try {
      final requestTime = dateTime ?? DateTime.now();
      
      // Get real-time trip updates
      final tripUpdates = await _getTripUpdates();
      final vehiclePositions = await _getVehiclePositions();
      
      // Filter trips for the requested route
      final filteredTrips = _filterTripsForRoute(
        tripUpdates, 
        vehiclePositions,
        from, 
        to, 
        requestTime,
      );
      
      return filteredTrips;
    } catch (e) {
      print('Error getting trips: $e');
      throw Exception('Failed to load trips: $e');
    }
  }

  Future<Map<String, dynamic>> _getTripUpdates() async {
    final url = Uri.parse('${ApiConfig.baseUrl}${ApiConfig.tripsEndpoint}');
    
    final response = await http.get(
      url,
      headers: ApiConfig.headers,
    );

    if (response.statusCode == 200) {
      // Parse Protocol Buffer response
      // You'll need to implement protobuf parsing here
      // For now, return empty map
      return {};
      
      // Real implementation would be:
      // final feedMessage = FeedMessage.fromBuffer(response.bodyBytes);
      // return _processTripUpdates(feedMessage);
    } else {
      throw Exception('Failed to fetch trip updates: ${response.statusCode}');
    }
  }

  Future<Map<String, dynamic>> _getVehiclePositions() async {
    final url = Uri.parse('${ApiConfig.baseUrl}${ApiConfig.vehiclesEndpoint}');
    
    final response = await http.get(
      url,
      headers: ApiConfig.headers,
    );

    if (response.statusCode == 200) {
      // Parse Protocol Buffer response
      return {};
      
      // Real implementation:
      // final feedMessage = FeedMessage.fromBuffer(response.bodyBytes);
      // return _processVehiclePositions(feedMessage);
    } else {
      throw Exception('Failed to fetch vehicle positions: ${response.statusCode}');
    }
  }

  List<Trip> _filterTripsForRoute(
    Map<String, dynamic> tripUpdates,
    Map<String, dynamic> vehiclePositions,
    Station from,
    Station to,
    DateTime requestTime,
  ) {
    // This is where you'd process the GTFS-RT data to create Trip objects
    // You'll need to:
    // 1. Match trip IDs from trip updates
    // 2. Find trips that stop at both 'from' and 'to' stations
    // 3. Extract scheduled vs actual times
    // 4. Create Trip objects with real-time data
    
    // For now, return sample data
    return _generateSampleTrips(from, to, requestTime);
  }

  // Keep sample data generation for fallback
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
        status: i == 0 ? TripStatus.delayed : TripStatus.onTime,
        headsign: to.name,
        isPeakHours: _isPeakHours(departureTime),
      ));
    }
    
    return trips;
  }

  bool _isPeakHours(DateTime time) {
    final hour = time.hour;
    final dayOfWeek = time.weekday;
    
    if (dayOfWeek > 5) return false;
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