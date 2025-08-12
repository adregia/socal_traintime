import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:archive/archive.dart';
import 'package:csv/csv.dart';
import '../models/station.dart';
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
}