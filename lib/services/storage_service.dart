import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/saved_trip.dart';

class StorageService {
  static const String _savedTripsKey = 'saved_trips';
  static const String _settingsKey = 'settings';

  Future<List<SavedTrip>> getSavedTrips() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(_savedTripsKey);
      
      if (jsonString == null) return [];
      
      final jsonList = jsonDecode(jsonString) as List;
      return jsonList
          .map((json) => SavedTrip.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<bool> saveTrip(SavedTrip trip) async {
    try {
      final trips = await getSavedTrips();
      
      // Check if trip already exists
      if (!trips.any((existingTrip) => existingTrip.id == trip.id)) {
        trips.add(trip);
        await _saveTripsToStorage(trips);
      }
      
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> removeTrip(String tripId) async {
    try {
      final trips = await getSavedTrips();
      trips.removeWhere((trip) => trip.id == tripId);
      await _saveTripsToStorage(trips);
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> updateTrip(SavedTrip updatedTrip) async {
    try {
      final trips = await getSavedTrips();
      final index = trips.indexWhere((trip) => trip.id == updatedTrip.id);
      
      if (index != -1) {
        trips[index] = updatedTrip;
        await _saveTripsToStorage(trips);
        return true;
      }
      
      return false;
    } catch (e) {
      return false;
    }
  }

  Future<void> _saveTripsToStorage(List<SavedTrip> trips) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = jsonEncode(trips.map((trip) => trip.toJson()).toList());
    await prefs.setString(_savedTripsKey, jsonString);
  }

  Future<Map<String, dynamic>> getSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(_settingsKey);
      
      if (jsonString == null) {
        return {
          'notifications_enabled': true,
          'default_notification_minutes': 10,
          'dark_mode': false,
        };
      }
      
      return jsonDecode(jsonString) as Map<String, dynamic>;
    } catch (e) {
      return {
        'notifications_enabled': true,
        'default_notification_minutes': 10,
        'dark_mode': false,
      };
    }
  }

  Future<bool> saveSettings(Map<String, dynamic> settings) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = jsonEncode(settings);
      await prefs.setString(_settingsKey, jsonString);
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> isTripSaved(String fromStationId, String toStationId) async {
    final trips = await getSavedTrips();
    return trips.any((trip) =>
        trip.fromStation.id == fromStationId &&
        trip.toStation.id == toStationId);
  }
}