import 'package:http/http.dart' as http;
import 'package:gtfs_realtime_bindings/gtfs_realtime_bindings.dart' as gtfs_rt;
import '../models/station.dart';
import '../models/trip.dart';
import '../config/api_config.dart';
import 'gtfs_parser.dart';

class MetrolinkService {
  final GtfsParser _gtfsParser = GtfsParser();
  
  Map<String, String> get _headers {
    return ApiConfig.headers;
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
    try {
      return await _gtfsParser.parseStaticStations();
    } catch (e) {
      print('Failed to load real station data, using sample: $e');
      return _sampleStations;
    }
  }

  Future<List<Trip>> getTrips(Station from, Station to, {DateTime? dateTime}) async {
    try {
      final requestTime = dateTime ?? DateTime.now();
      
      // Fetch real-time trip data
      final realTrips = await _fetchRealTimeTrips(from, to, requestTime);
      
      if (realTrips.isNotEmpty) {
        return realTrips;
      } else {
        // Fallback to sample data if real API fails
        print('No real trip data found, using sample data');
        return _generateSampleTrips(from, to, requestTime);
      }
    } catch (e) {
      print('Error fetching trips: $e');
      // Fallback to sample data
      return _generateSampleTrips(from, to, DateTime.now());
    }
  }

  Future<List<Trip>> _fetchRealTimeTrips(Station from, Station to, DateTime requestTime) async {
    try {
      // Fetch GTFS-RT trip updates
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}${ApiConfig.tripsEndpoint}'),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        final feedMessage = gtfs_rt.FeedMessage.fromBuffer(response.bodyBytes);
        final trips = <Trip>[];
        
        for (final entity in feedMessage.entity) {
          if (entity.hasTripUpdate()) {
            final tripUpdate = entity.tripUpdate;
            final trip = tripUpdate.trip;
            
            // Filter trips based on departure/arrival stations
            // Note: This requires static GTFS data to map stop sequences to stations
            final tripData = await _createTripFromGtfsRt(tripUpdate, from, to, requestTime);
            if (tripData != null) {
              trips.add(tripData);
            }
          }
        }
        
        // Sort by departure time
        trips.sort((a, b) => a.scheduledDeparture.compareTo(b.scheduledDeparture));
        return trips.take(10).toList(); // Limit to 10 trips
        
      } else {
        print('API returned status ${response.statusCode}');
        return [];
      }
    } catch (e) {
      print('Error fetching real-time trips: $e');
      return [];
    }
  }

  Future<Trip?> _createTripFromGtfsRt(gtfs_rt.TripUpdate tripUpdate, Station from, Station to, DateTime requestTime) async {
    try {
      final trip = tripUpdate.trip;
      DateTime? scheduledDeparture;
      DateTime? scheduledArrival;
      DateTime? actualDeparture;
      DateTime? actualArrival;
      
      // Find departure and arrival stop time updates
      for (final stopTimeUpdate in tripUpdate.stopTimeUpdate) {
        final stopId = stopTimeUpdate.stopId;
        
        if (stopId == from.id && stopTimeUpdate.hasDeparture()) {
          scheduledDeparture = DateTime.fromMillisecondsSinceEpoch(
            (stopTimeUpdate.departure.time * 1000).toInt()
          );
          if (stopTimeUpdate.departure.hasDelay()) {
            actualDeparture = scheduledDeparture.add(
              Duration(seconds: stopTimeUpdate.departure.delay)
            );
          }
        }
        
        if (stopId == to.id && stopTimeUpdate.hasArrival()) {
          scheduledArrival = DateTime.fromMillisecondsSinceEpoch(
            (stopTimeUpdate.arrival.time * 1000).toInt()
          );
          if (stopTimeUpdate.arrival.hasDelay()) {
            actualArrival = scheduledArrival.add(
              Duration(seconds: stopTimeUpdate.arrival.delay)
            );
          }
        }
      }
      
      // Only create trip if we have both departure and arrival times
      if (scheduledDeparture != null && scheduledArrival != null) {
        // Filter out trips that have already departed (with some buffer)
        if (scheduledDeparture.isBefore(requestTime.subtract(Duration(minutes: 5)))) {
          return null;
        }
        
        final delay = actualDeparture != null 
            ? actualDeparture.difference(scheduledDeparture).inMinutes 
            : 0;
            
        return Trip(
          id: trip.tripId,
          routeId: trip.routeId,
          routeName: _getRouteName(trip.routeId),
          routeColor: _getRouteColor(trip.routeId),
          fromStation: from,
          toStation: to,
          scheduledDeparture: scheduledDeparture,
          scheduledArrival: scheduledArrival,
          actualDeparture: actualDeparture,
          actualArrival: actualArrival,
          duration: scheduledArrival.difference(scheduledDeparture),
          track: 'TBD', // Track info not typically in GTFS-RT
          status: delay > 5 ? TripStatus.delayed : TripStatus.onTime,
          headsign: to.name,
          isPeakHours: _isPeakHours(scheduledDeparture),
        );
      }
      
      return null;
    } catch (e) {
      print('Error creating trip from GTFS-RT data: $e');
      return null;
    }
  }

  String _getRouteName(String routeId) {
    // Map route IDs to readable names
    // This would typically come from static GTFS data
    switch (routeId.toUpperCase()) {
      case 'AV': return 'Antelope Valley Line';
      case 'IE': return 'Inland Empire Line';
      case 'OC': return 'Orange County Line';
      case 'RIV': return 'Riverside Line';
      case 'SB': return 'San Bernardino Line';
      case 'VC': return 'Ventura County Line';
      case '91': return '91 Line';
      default: return routeId;
    }
  }

  String _getRouteColor(String routeId) {
    // Map route IDs to colors
    switch (routeId.toUpperCase()) {
      case 'AV': return '#4CAF50';
      case 'IE': return '#FF9800';
      case 'OC': return '#F57C00';
      case 'RIV': return '#2196F3';
      case 'SB': return '#9C27B0';
      case 'VC': return '#E91E63';
      case '91': return '#607D8B';
      default: return '#0066CC';
    }
  }

  Future<List<Trip>> getRealTimeUpdates(List<String> tripIds) async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}${ApiConfig.tripsEndpoint}'),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        final feedMessage = gtfs_rt.FeedMessage.fromBuffer(response.bodyBytes);
        final updatedTrips = <Trip>[];
        
        for (final entity in feedMessage.entity) {
          if (entity.hasTripUpdate() && tripIds.contains(entity.tripUpdate.trip.tripId)) {
            // Parse trip update data
            final tripUpdate = entity.tripUpdate;
            
            // You would need to create Trip objects from the real-time data
            // This requires matching with static GTFS data for station info
            // For now, we'll return an empty list as this needs static data integration
          }
        }
        
        return updatedTrips;
      } else {
        print('Failed to fetch real-time data: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      print('Error fetching real-time updates: $e');
      return [];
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