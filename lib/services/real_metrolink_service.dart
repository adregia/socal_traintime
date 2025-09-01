import 'package:http/http.dart' as http;
import 'package:gtfs_realtime_bindings/gtfs_realtime_bindings.dart' as gtfs_rt;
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
      
      // Fetch static schedule data (complete daily schedule)
      final staticTrips = await _gtfsParser.parseStaticTrips(from, to, requestTime);
      print('Found ${staticTrips.length} static trips');
      
      // Fetch real-time updates
      final realtimeUpdates = await _fetchRealTimeTrips(from, to, requestTime);
      print('Found ${realtimeUpdates.length} real-time updates');
      
      // Merge static and real-time data
      final mergedTrips = _mergeStaticAndRealTime(staticTrips, realtimeUpdates);
      
      return mergedTrips;
      
    } catch (e) {
      print('Error fetching trips: $e');
      return [];
    }
  }

  List<Trip> _mergeStaticAndRealTime(List<Trip> staticTrips, List<Trip> realtimeTrips) {
    final mergedTrips = <Trip>[];
    final realtimeMap = <String, Trip>{};
    
    // Index real-time trips by ID for quick lookup
    for (final rtTrip in realtimeTrips) {
      realtimeMap[rtTrip.id] = rtTrip;
    }
    
    // Merge static trips with real-time data when available
    for (final staticTrip in staticTrips) {
      final realtimeTrip = realtimeMap[staticTrip.id];
      
      if (realtimeTrip != null) {
        // Create merged trip with real-time updates
        mergedTrips.add(Trip(
          id: staticTrip.id,
          routeId: staticTrip.routeId,
          routeName: staticTrip.routeName,
          routeColor: staticTrip.routeColor,
          fromStation: staticTrip.fromStation,
          toStation: staticTrip.toStation,
          scheduledDeparture: staticTrip.scheduledDeparture,
          scheduledArrival: staticTrip.scheduledArrival,
          actualDeparture: realtimeTrip.actualDeparture,
          actualArrival: realtimeTrip.actualArrival,
          duration: staticTrip.duration,
          track: realtimeTrip.track,
          status: realtimeTrip.status, // Use real-time status
          headsign: staticTrip.headsign,
          isPeakHours: staticTrip.isPeakHours,
        ));
        
        // Remove from real-time map as it's been processed
        realtimeMap.remove(staticTrip.id);
      } else {
        // Use static trip as-is (no real-time data available)
        mergedTrips.add(staticTrip);
      }
    }
    
    // Add any remaining real-time trips that weren't in static data
    // (These might be extra services or temporary trips)
    for (final remainingRtTrip in realtimeMap.values) {
      mergedTrips.add(remainingRtTrip);
    }
    
    // Sort by departure time
    mergedTrips.sort((a, b) => a.scheduledDeparture.compareTo(b.scheduledDeparture));
    
    print('Merged result: ${mergedTrips.length} total trips');
    return mergedTrips;
  }

  Future<List<Trip>> _fetchRealTimeTrips(Station from, Station to, DateTime requestTime) async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}${ApiConfig.tripsEndpoint}'),
        headers: ApiConfig.headers,
      );

      if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
        final feedMessage = gtfs_rt.FeedMessage.fromBuffer(response.bodyBytes);
        final trips = <Trip>[];
        
        print('Processing ${feedMessage.entity.length} entities from GTFS-RT feed');
        int tripUpdateCount = 0;
        int processedCount = 0;
        
        for (final entity in feedMessage.entity) {
          if (entity.hasTripUpdate()) {
            tripUpdateCount++;
            final tripUpdate = entity.tripUpdate;
            print('Processing trip ${tripUpdate.trip.tripId} on route ${tripUpdate.trip.routeId}');
            
            final tripData = await _createTripFromGtfsRt(tripUpdate, from, to, requestTime);
            if (tripData != null) {
              processedCount++;
              trips.add(tripData);
              print('Added trip: ${tripData.id} departing at ${tripData.scheduledDeparture}');
            }
          }
        }
        
        print('Found $tripUpdateCount trip updates, processed $processedCount valid trips');
        print('Final trip count after filtering: ${trips.length}');
        
        // Sort by departure time
        trips.sort((a, b) => a.scheduledDeparture.compareTo(b.scheduledDeparture));
        return trips.take(10).toList();
        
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
      int? fromStopSequence;
      int? toStopSequence;
      
      print('  Trip ${trip.tripId}: Looking for stops ${from.id} -> ${to.id}');
      print('  Available stops in this trip:');
      
      // Find departure and arrival stop time updates
      for (final stopTimeUpdate in tripUpdate.stopTimeUpdate) {
        final stopId = stopTimeUpdate.stopId;
        final stopSequence = stopTimeUpdate.hasStopSequence() ? stopTimeUpdate.stopSequence : null;
        print('    Stop: $stopId (sequence: $stopSequence)');
        
        if (stopId == from.id) {
          fromStopSequence = stopSequence;
          if (stopTimeUpdate.hasDeparture()) {
            scheduledDeparture = DateTime.fromMillisecondsSinceEpoch(
              (stopTimeUpdate.departure.time * 1000).toInt()
            );
            if (stopTimeUpdate.departure.hasDelay()) {
              actualDeparture = scheduledDeparture.add(
                Duration(seconds: stopTimeUpdate.departure.delay)
              );
            }
            print('    Found departure from ${from.id} at $scheduledDeparture');
          }
        }
        
        if (stopId == to.id) {
          toStopSequence = stopSequence;
          if (stopTimeUpdate.hasArrival()) {
            scheduledArrival = DateTime.fromMillisecondsSinceEpoch(
              (stopTimeUpdate.arrival.time * 1000).toInt()
            );
            if (stopTimeUpdate.arrival.hasDelay()) {
              actualArrival = scheduledArrival.add(
                Duration(seconds: stopTimeUpdate.arrival.delay)
              );
            }
            print('    Found arrival at ${to.id} at $scheduledArrival');
          }
        }
      }
      
      // Only create trip if we have both departure and arrival times
      if (scheduledDeparture != null && scheduledArrival != null) {
        // Check direction using stop sequence if available, otherwise use time
        bool correctDirection = true;
        
        if (fromStopSequence != null && toStopSequence != null) {
          correctDirection = fromStopSequence < toStopSequence;
          if (!correctDirection) {
            print('    REJECTED: Wrong direction by sequence ($fromStopSequence -> $toStopSequence)');
            return null;
          }
        } else {
          // Fallback to time-based check, but be more lenient
          if (scheduledArrival.isBefore(scheduledDeparture)) {
            // Only reject if the time difference is significant (more than travel time makes sense)
            final timeDiff = scheduledDeparture.difference(scheduledArrival).inMinutes;
            if (timeDiff > 10) { // Allow some flexibility for short routes
              print('    REJECTED: Wrong direction by time (arrival $timeDiff minutes before departure)');
              return null;
            } else {
              // Swap the times - this might be a data issue where arrival/departure are mixed up
              final temp = scheduledDeparture;
              scheduledDeparture = scheduledArrival;
              scheduledArrival = temp;
              
              final tempActual = actualDeparture;
              actualDeparture = actualArrival;
              actualArrival = tempActual;
              
              print('    WARNING: Swapped departure/arrival times due to apparent data issue');
            }
          }
        }
        
        // Filter out trips that have already departed (with some buffer)
        if (scheduledDeparture!.isBefore(requestTime.subtract(Duration(minutes: 5)))) {
          print('    REJECTED: Trip already departed (${scheduledDeparture} vs ${requestTime})');
          return null;
        }
        
        final delay = actualDeparture != null 
            ? actualDeparture.difference(scheduledDeparture).inMinutes 
            : 0;
        
        print('    ACCEPTED: Creating trip ${trip.tripId}');
            
        return Trip(
          id: trip.tripId,
          routeId: trip.routeId,
          routeName: _getRouteName(trip.routeId),
          routeColor: _getRouteColor(trip.routeId),
          fromStation: from,
          toStation: to,
          scheduledDeparture: scheduledDeparture,
          scheduledArrival: scheduledArrival!,
          actualDeparture: actualDeparture,
          actualArrival: actualArrival,
          duration: scheduledArrival.difference(scheduledDeparture),
          track: 'TBD', // Track info not typically in GTFS-RT
          status: delay > 5 ? TripStatus.delayed : TripStatus.onTime,
          headsign: to.name,
          isPeakHours: _isPeakHours(scheduledDeparture),
        );
      } else {
        print('    REJECTED: Missing departure (${scheduledDeparture != null}) or arrival (${scheduledArrival != null}) times');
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