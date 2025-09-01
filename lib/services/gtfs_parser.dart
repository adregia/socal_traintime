import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:archive/archive.dart';
import 'package:csv/csv.dart';
import '../models/station.dart';
import '../models/trip.dart';
import '../config/api_config.dart';

class GtfsParser {
  static const String cacheKey = 'gtfs_static_data';
  
  /// Download and parse GTFS static data
  Future<List<Station>> parseStaticStations() async {
    try {
      // Download GTFS zip file
      final response = await http.get(Uri.parse(ApiConfig.staticGtfsUrl));
      if (response.statusCode != 200) {
        throw Exception('Failed to download GTFS data: ${response.statusCode}');
      }
      
      // Extract ZIP file
      final archive = ZipDecoder().decodeBytes(response.bodyBytes);
      
      // Find and parse stops.txt
      final stopsFile = archive.findFile('stops.txt');
      if (stopsFile == null) {
        throw Exception('stops.txt not found in GTFS data');
      }
      
      final stopsContent = utf8.decode(stopsFile.content as List<int>);
      final stopsCsv = const CsvToListConverter().convert(stopsContent);
      
      // Parse routes.txt to get route colors
      final routeColors = await _parseRoutes(archive);
      
      // Convert CSV to Station objects
      return _parseStationsFromCsv(stopsCsv, routeColors);
    } catch (e) {
      print('Error parsing GTFS static data: $e');
      // Return sample data as fallback
      return _getSampleStations();
    }
  }
  
  List<Station> _parseStationsFromCsv(List<List<dynamic>> csv, Map<String, String> routeColors) {
    if (csv.isEmpty) return [];
    
    final headers = csv.first.map((e) => e.toString()).toList();
    final stations = <Station>[];
    
    // Find column indices
    final stopIdIndex = headers.indexOf('stop_id');
    final stopNameIndex = headers.indexOf('stop_name');
    final stopLatIndex = headers.indexOf('stop_lat');
    final stopLonIndex = headers.indexOf('stop_lon');
    final stopCodeIndex = headers.indexOf('stop_code');
    
    if (stopIdIndex == -1 || stopNameIndex == -1) {
      throw Exception('Required columns not found in stops.txt');
    }
    
    for (int i = 1; i < csv.length; i++) {
      final row = csv[i];
      
      try {
        final stopId = row[stopIdIndex]?.toString() ?? '';
        final stopName = row[stopNameIndex]?.toString() ?? '';
        final stopLat = double.tryParse(row[stopLatIndex]?.toString() ?? '0') ?? 0.0;
        final stopLon = double.tryParse(row[stopLonIndex]?.toString() ?? '0') ?? 0.0;
        final stopCode = stopCodeIndex != -1 ? (row[stopCodeIndex]?.toString() ?? '') : '';
        
        // Skip invalid entries
        if (stopId.isEmpty || stopName.isEmpty) continue;
        
        // Determine which routes serve this station (this would require parsing routes.txt and stop_times.txt)
        final lines = _getRoutesForStation(stopId); // Implement based on your needs
        
        stations.add(Station(
          id: stopId,
          name: stopName,
          code: stopCode,
          latitude: stopLat,
          longitude: stopLon,
          lines: lines,
        ));
      } catch (e) {
        print('Error parsing station row $i: $e');
        continue;
      }
    }
    
    return stations;
  }
  
  Future<Map<String, String>> _parseRoutes(Archive archive) async {
    try {
      final routesFile = archive.findFile('routes.txt');
      if (routesFile == null) return {};
      
      final routesContent = utf8.decode(routesFile.content as List<int>);
      final routesCsv = const CsvToListConverter().convert(routesContent);
      
      if (routesCsv.isEmpty) return {};
      
      final headers = routesCsv.first.map((e) => e.toString()).toList();
      final routeIdIndex = headers.indexOf('route_id');
      final routeColorIndex = headers.indexOf('route_color');
      
      final colors = <String, String>{};
      
      for (int i = 1; i < routesCsv.length; i++) {
        final row = routesCsv[i];
        final routeId = row[routeIdIndex]?.toString() ?? '';
        final routeColor = row[routeColorIndex]?.toString() ?? 'FF0066CC';
        
        if (routeId.isNotEmpty) {
          colors[routeId] = '#$routeColor';
        }
      }
      
      return colors;
    } catch (e) {
      print('Error parsing routes: $e');
      return {};
    }
  }
  
  List<String> _getRoutesForStation(String stopId) {
    // This is a simplified implementation
    // In reality, you'd need to cross-reference with stop_times.txt and trips.txt
    // to determine which routes serve each station
    
    // For now, return some common Metrolink lines based on station patterns
    final commonLines = ['Antelope Valley', 'Orange County', 'Riverside', 'San Bernardino', 'Ventura County'];
    
    // You could implement logic here based on stop naming patterns or other data
    return commonLines.take(2).toList(); // Just return first 2 as example
  }
  
  List<Station> _getSampleStations() {
    // Fallback sample data
    return const [
      Station(
        id: 'LAUS',
        name: 'Los Angeles Union Station',
        code: 'LAUS',
        latitude: 34.055691,
        longitude: -118.234944,
        lines: ['Antelope Valley', 'Orange County', 'Riverside', 'San Bernardino', 'Ventura County'],
      ),
      // Add more sample stations...
    ];
  }

  /// Parse static GTFS schedule data to get trips between stations
  Future<List<Trip>> parseStaticTrips(Station from, Station to, DateTime requestTime) async {
    try {
      // Download GTFS zip file
      final response = await http.get(Uri.parse(ApiConfig.staticGtfsUrl));
      if (response.statusCode != 200) {
        throw Exception('Failed to download GTFS data: ${response.statusCode}');
      }
      
      // Extract ZIP file
      final archive = ZipDecoder().decodeBytes(response.bodyBytes);
      
      // Parse required files
      final routes = await _parseRoutesMap(archive);
      final trips = await _parseTripsMap(archive);
      final stopTimes = await _parseStopTimes(archive, from, to);
      
      // Combine data to create Trip objects
      return _buildTripsFromStaticData(routes, trips, stopTimes, from, to, requestTime);
      
    } catch (e) {
      print('Error parsing static trips: $e');
      return [];
    }
  }

  Future<Map<String, Map<String, dynamic>>> _parseRoutesMap(Archive archive) async {
    try {
      final routesFile = archive.findFile('routes.txt');
      if (routesFile == null) return {};
      
      final routesContent = utf8.decode(routesFile.content as List<int>);
      final routesCsv = const CsvToListConverter().convert(routesContent);
      
      if (routesCsv.isEmpty) return {};
      
      final headers = routesCsv.first.map((e) => e.toString()).toList();
      final routeIdIndex = headers.indexOf('route_id');
      final routeShortNameIndex = headers.indexOf('route_short_name');
      final routeLongNameIndex = headers.indexOf('route_long_name');
      final routeColorIndex = headers.indexOf('route_color');
      
      final routes = <String, Map<String, dynamic>>{};
      
      for (int i = 1; i < routesCsv.length; i++) {
        final row = routesCsv[i];
        final routeId = row[routeIdIndex]?.toString() ?? '';
        
        if (routeId.isNotEmpty) {
          routes[routeId] = {
            'short_name': row[routeShortNameIndex]?.toString() ?? '',
            'long_name': row[routeLongNameIndex]?.toString() ?? routeId,
            'color': '#${row[routeColorIndex]?.toString() ?? '0066CC'}',
          };
        }
      }
      
      return routes;
    } catch (e) {
      print('Error parsing routes: $e');
      return {};
    }
  }

  Future<Map<String, Map<String, dynamic>>> _parseTripsMap(Archive archive) async {
    try {
      final tripsFile = archive.findFile('trips.txt');
      if (tripsFile == null) return {};
      
      final tripsContent = utf8.decode(tripsFile.content as List<int>);
      final tripsCsv = const CsvToListConverter().convert(tripsContent);
      
      if (tripsCsv.isEmpty) return {};
      
      final headers = tripsCsv.first.map((e) => e.toString()).toList();
      final routeIdIndex = headers.indexOf('route_id');
      final serviceIdIndex = headers.indexOf('service_id');
      final tripIdIndex = headers.indexOf('trip_id');
      final tripHeadsignIndex = headers.indexOf('trip_headsign');
      final directionIdIndex = headers.indexOf('direction_id');
      
      final trips = <String, Map<String, dynamic>>{};
      
      for (int i = 1; i < tripsCsv.length; i++) {
        final row = tripsCsv[i];
        final tripId = row[tripIdIndex]?.toString() ?? '';
        
        if (tripId.isNotEmpty) {
          trips[tripId] = {
            'route_id': row[routeIdIndex]?.toString() ?? '',
            'service_id': row[serviceIdIndex]?.toString() ?? '',
            'headsign': row[tripHeadsignIndex]?.toString() ?? '',
            'direction_id': int.tryParse(row[directionIdIndex]?.toString() ?? '0') ?? 0,
          };
        }
      }
      
      return trips;
    } catch (e) {
      print('Error parsing trips: $e');
      return {};
    }
  }

  Future<List<Map<String, dynamic>>> _parseStopTimes(Archive archive, Station from, Station to) async {
    try {
      final stopTimesFile = archive.findFile('stop_times.txt');
      if (stopTimesFile == null) return [];
      
      final stopTimesContent = utf8.decode(stopTimesFile.content as List<int>);
      final stopTimesCsv = const CsvToListConverter().convert(stopTimesContent);
      
      if (stopTimesCsv.isEmpty) return [];
      
      final headers = stopTimesCsv.first.map((e) => e.toString()).toList();
      final tripIdIndex = headers.indexOf('trip_id');
      final arrivalTimeIndex = headers.indexOf('arrival_time');
      final departureTimeIndex = headers.indexOf('departure_time');
      final stopIdIndex = headers.indexOf('stop_id');
      final stopSequenceIndex = headers.indexOf('stop_sequence');
      
      final stopTimes = <Map<String, dynamic>>[];
      final relevantTripIds = <String>{};
      
      // First pass: find trips that include both stations
      final tripsWithFromStation = <String>{};
      final tripsWithToStation = <String>{};
      
      for (int i = 1; i < stopTimesCsv.length; i++) {
        final row = stopTimesCsv[i];
        final tripId = row[tripIdIndex]?.toString() ?? '';
        final stopId = row[stopIdIndex]?.toString() ?? '';
        
        if (stopId == from.id) {
          tripsWithFromStation.add(tripId);
        }
        if (stopId == to.id) {
          tripsWithToStation.add(tripId);
        }
      }
      
      relevantTripIds.addAll(tripsWithFromStation.intersection(tripsWithToStation));
      
      // Second pass: collect stop times for relevant trips
      for (int i = 1; i < stopTimesCsv.length; i++) {
        final row = stopTimesCsv[i];
        final tripId = row[tripIdIndex]?.toString() ?? '';
        
        if (relevantTripIds.contains(tripId)) {
          final stopId = row[stopIdIndex]?.toString() ?? '';
          
          if (stopId == from.id || stopId == to.id) {
            stopTimes.add({
              'trip_id': tripId,
              'arrival_time': row[arrivalTimeIndex]?.toString() ?? '',
              'departure_time': row[departureTimeIndex]?.toString() ?? '',
              'stop_id': stopId,
              'stop_sequence': int.tryParse(row[stopSequenceIndex]?.toString() ?? '0') ?? 0,
            });
          }
        }
      }
      
      return stopTimes;
    } catch (e) {
      print('Error parsing stop times: $e');
      return [];
    }
  }

  List<Trip> _buildTripsFromStaticData(
    Map<String, Map<String, dynamic>> routes,
    Map<String, Map<String, dynamic>> trips,
    List<Map<String, dynamic>> stopTimes,
    Station from,
    Station to,
    DateTime requestTime,
  ) {
    final tripsList = <Trip>[];
    final tripMap = <String, Map<String, dynamic>>{};
    
    // Group stop times by trip
    for (final stopTime in stopTimes) {
      final tripId = stopTime['trip_id'] as String;
      if (!tripMap.containsKey(tripId)) {
        tripMap[tripId] = {
          'from_departure': null,
          'to_arrival': null,
          'from_sequence': null,
          'to_sequence': null,
        };
      }
      
      final stopId = stopTime['stop_id'] as String;
      if (stopId == from.id) {
        tripMap[tripId]!['from_departure'] = stopTime['departure_time'];
        tripMap[tripId]!['from_sequence'] = stopTime['stop_sequence'];
      } else if (stopId == to.id) {
        tripMap[tripId]!['to_arrival'] = stopTime['arrival_time'];
        tripMap[tripId]!['to_sequence'] = stopTime['stop_sequence'];
      }
    }
    
    // Build Trip objects
    for (final entry in tripMap.entries) {
      final tripId = entry.key;
      final data = entry.value;
      
      final fromDepartureStr = data['from_departure'] as String?;
      final toArrivalStr = data['to_arrival'] as String?;
      final fromSequence = data['from_sequence'] as int?;
      final toSequence = data['to_sequence'] as int?;
      
      if (fromDepartureStr != null && toArrivalStr != null && 
          fromSequence != null && toSequence != null &&
          fromSequence < toSequence) {
        
        // Parse GTFS time format (HH:MM:SS, can be > 24:00:00)
        final scheduledDeparture = _parseGtfsTime(fromDepartureStr, requestTime);
        final scheduledArrival = _parseGtfsTime(toArrivalStr, requestTime);
        
        if (scheduledDeparture != null && scheduledArrival != null) {
          final tripData = trips[tripId];
          final routeData = tripData != null ? routes[tripData['route_id']] : null;
          
          // Filter out trips that have already departed
          if (scheduledDeparture.isAfter(requestTime.subtract(Duration(minutes: 5)))) {
            tripsList.add(Trip(
              id: tripId,
              routeId: tripData?['route_id'] ?? 'UNKNOWN',
              routeName: routeData?['long_name'] ?? 'Unknown Route',
              routeColor: routeData?['color'] ?? '#0066CC',
              fromStation: from,
              toStation: to,
              scheduledDeparture: scheduledDeparture,
              scheduledArrival: scheduledArrival,
              actualDeparture: null, // Will be filled by real-time data
              actualArrival: null,   // Will be filled by real-time data
              duration: scheduledArrival.difference(scheduledDeparture),
              track: 'TBD',
              status: TripStatus.scheduled, // Default status for static data
              headsign: tripData?['headsign'] ?? to.name,
              isPeakHours: _isPeakHours(scheduledDeparture),
            ));
          }
        }
      }
    }
    
    // Sort by departure time and limit results
    tripsList.sort((a, b) => a.scheduledDeparture.compareTo(b.scheduledDeparture));
    return tripsList.take(20).toList(); // Show more trips for full schedule
  }

  DateTime? _parseGtfsTime(String timeStr, DateTime baseDate) {
    try {
      final parts = timeStr.split(':');
      if (parts.length != 3) return null;
      
      int hours = int.parse(parts[0]);
      final minutes = int.parse(parts[1]);
      final seconds = int.parse(parts[2]);
      
      // Handle times after midnight (25:30:00 = 1:30 AM next day)
      int dayOffset = 0;
      if (hours >= 24) {
        dayOffset = hours ~/ 24;
        hours = hours % 24;
      }
      
      return DateTime(
        baseDate.year,
        baseDate.month,
        baseDate.day + dayOffset,
        hours,
        minutes,
        seconds,
      );
    } catch (e) {
      return null;
    }
  }

  bool _isPeakHours(DateTime time) {
    final hour = time.hour;
    final dayOfWeek = time.weekday;
    
    // Weekdays only
    if (dayOfWeek > 5) return false;
    
    // Morning peak: 6-9 AM, Evening peak: 4-7 PM
    return (hour >= 6 && hour < 9) || (hour >= 16 && hour < 19);
  }
}