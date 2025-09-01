import 'package:flutter/material.dart';
import '../models/station.dart';
import '../models/trip.dart';
import '../services/real_metrolink_service.dart';

class TripProvider extends ChangeNotifier {
  final RealMetrolinkService _metrolinkService = RealMetrolinkService();
  
  Station? _fromStation;
  Station? _toStation;
  List<Trip> _trips = [];
  List<Station> _stations = [];
  bool _isLoading = false;
  String? _error;
  bool _hasSearched = false;

  Station? get fromStation => _fromStation;
  Station? get toStation => _toStation;
  List<Trip> get trips => _trips;
  List<Station> get stations => _stations;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get hasSearched => _hasSearched;

  bool get canSearchTrips => _fromStation != null && _toStation != null;

  Future<void> loadStations() async {
    _setLoading(true);
    try {
      _stations = await _metrolinkService.getAllStations();
      _error = null;
    } catch (e) {
      _error = e.toString();
    }
    _setLoading(false);
  }

  void setFromStation(Station? station) {
    if (_fromStation != station) {
      _fromStation = station;
      _clearTrips();
      notifyListeners();
    }
  }

  void setToStation(Station? station) {
    if (_toStation != station) {
      _toStation = station;
      _clearTrips();
      notifyListeners();
    }
  }

  void swapStations() {
    final temp = _fromStation;
    _fromStation = _toStation;
    _toStation = temp;
    _clearTrips();
    notifyListeners();
  }

  Future<void> searchTrips({DateTime? dateTime}) async {
    if (!canSearchTrips) return;

    _setLoading(true);
    try {
      _trips = await _metrolinkService.getTrips(
        _fromStation!,
        _toStation!,
        dateTime: dateTime,
      );
      _error = null;
      _hasSearched = true;
    } catch (e) {
      _error = e.toString();
      _trips = [];
      _hasSearched = true;
    }
    _setLoading(false);
  }

  Future<void> refreshTrips() async {
    if (canSearchTrips) {
      await searchTrips();
    }
  }

  Future<List<Station>> searchStations(String query) async {
    try {
      return await _metrolinkService.searchStations(query);
    } catch (e) {
      return [];
    }
  }

  void _clearTrips() {
    _trips = [];
    _hasSearched = false;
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