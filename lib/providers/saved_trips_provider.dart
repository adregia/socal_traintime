import 'package:flutter/material.dart';
import '../models/saved_trip.dart';
import '../models/station.dart';
import '../services/storage_service.dart';
import '../services/notification_service.dart';

class SavedTripsProvider extends ChangeNotifier {
  final StorageService _storageService = StorageService();
  final NotificationService _notificationService = NotificationService();
  
  List<SavedTrip> _savedTrips = [];
  bool _isLoading = false;
  String? _error;

  List<SavedTrip> get savedTrips => _savedTrips;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadSavedTrips() async {
    _setLoading(true);
    try {
      _savedTrips = await _storageService.getSavedTrips();
      _error = null;
    } catch (e) {
      _error = e.toString();
    }
    _setLoading(false);
  }

  Future<bool> saveTrip({
    required Station fromStation,
    required Station toStation,
    String? customName,
    bool enableNotifications = false,
    int? notificationMinutes,
  }) async {
    try {
      final tripId = '${fromStation.id}_${toStation.id}_${DateTime.now().millisecondsSinceEpoch}';
      final tripName = customName ?? '${fromStation.name} → ${toStation.name}';

      final savedTrip = SavedTrip(
        id: tripId,
        name: tripName,
        fromStation: fromStation,
        toStation: toStation,
        createdAt: DateTime.now(),
        notificationsEnabled: enableNotifications,
        notificationMinutes: notificationMinutes,
      );

      final success = await _storageService.saveTrip(savedTrip);
      if (success) {
        _savedTrips.add(savedTrip);
        notifyListeners();
      }
      return success;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> removeTrip(String tripId) async {
    try {
      final success = await _storageService.removeTrip(tripId);
      if (success) {
        // Cancel any notifications for this trip
        await _notificationService.cancelTripNotifications(tripId);
        
        _savedTrips.removeWhere((trip) => trip.id == tripId);
        notifyListeners();
      }
      return success;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateTripNotifications({
    required String tripId,
    required bool enabled,
    int? minutes,
  }) async {
    try {
      final tripIndex = _savedTrips.indexWhere((trip) => trip.id == tripId);
      if (tripIndex == -1) return false;

      final updatedTrip = _savedTrips[tripIndex].copyWith(
        notificationsEnabled: enabled,
        notificationMinutes: minutes,
      );

      final success = await _storageService.updateTrip(updatedTrip);
      if (success) {
        _savedTrips[tripIndex] = updatedTrip;
        
        // Cancel existing notifications if disabled
        if (!enabled) {
          await _notificationService.cancelTripNotifications(tripId);
        }
        
        notifyListeners();
      }
      return success;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> isTripSaved(Station fromStation, Station toStation) async {
    return await _storageService.isTripSaved(fromStation.id, toStation.id);
  }

  SavedTrip? findSavedTrip(Station fromStation, Station toStation) {
    try {
      return _savedTrips.firstWhere(
        (trip) =>
            trip.fromStation.id == fromStation.id &&
            trip.toStation.id == toStation.id,
      );
    } catch (e) {
      return null;
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}