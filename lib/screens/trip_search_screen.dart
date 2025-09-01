import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/trip_provider.dart';
import '../providers/saved_trips_provider.dart';
import '../widgets/station_selector.dart';
import '../widgets/trip_list.dart';
import '../screens/saved_trips_screen.dart';

class TripSearchScreen extends StatefulWidget {
  const TripSearchScreen({super.key});

  @override
  State<TripSearchScreen> createState() => _TripSearchScreenState();
}

class _TripSearchScreenState extends State<TripSearchScreen> {
  DateTime selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TripProvider>().loadStations();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Consumer<TripProvider>(
        builder: (context, tripProvider, child) {
          return Column(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(16),
                    bottomRight: Radius.circular(16),
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildStationSelectors(tripProvider),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: _buildSearchButton(tripProvider),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 1,
                              child: _buildSaveButton(tripProvider),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Expanded(child: _buildTripList(tripProvider)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStationSelectors(TripProvider tripProvider) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          StationSelector(
            label: 'From',
            station: tripProvider.fromStation,
            onStationSelected: tripProvider.setFromStation,
            stations: tripProvider.stations,
          ),
          Divider(
            height: 1,
            color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
          ),
          Stack(
            children: [
              StationSelector(
                label: 'To',
                station: tripProvider.toStation,
                onStationSelected: tripProvider.setToStation,
                stations: tripProvider.stations,
              ),
              Positioned(
                right: 4,
                top: 8,
                child: Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
                    ),
                  ),
                  child: IconButton(
                    onPressed: tripProvider.swapStations,
                    icon: Icon(
                      Icons.swap_vert,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    iconSize: 20,
                    constraints: const BoxConstraints(
                      minWidth: 36,
                      minHeight: 36,
                    ),
                    padding: const EdgeInsets.all(6),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchButton(TripProvider tripProvider) {
    return ElevatedButton(
      onPressed: tripProvider.canSearchTrips && !tripProvider.isLoading
          ? () => tripProvider.searchTrips(dateTime: selectedDate)
          : null,
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 2,
      ),
      child: tripProvider.isLoading
          ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Text(
              'Search',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
    );
  }

  Widget _buildSaveButton(TripProvider tripProvider) {
    return Consumer<SavedTripsProvider>(
      builder: (context, savedTripsProvider, child) {
        return ElevatedButton(
          onPressed: tripProvider.canSearchTrips
              ? () => _showSaveTripDialog(
                  context,
                  tripProvider,
                  savedTripsProvider,
                )
              : null,
          style: ElevatedButton.styleFrom(
            foregroundColor: const Color(0xFF0066CC),
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 2,
          ),
          child: const Icon(Icons.bookmark_add),
        );
      },
    );
  }

  void _showSaveTripDialog(
    BuildContext context,
    TripProvider tripProvider,
    SavedTripsProvider savedTripsProvider,
  ) {
    String tripName =
        '${tripProvider.fromStation!.name} → ${tripProvider.toStation!.name}';
    bool enableNotifications = false;
    int notificationMinutes = 10;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Save Trip'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                decoration: const InputDecoration(
                  labelText: 'Trip Name',
                  border: OutlineInputBorder(),
                ),
                controller: TextEditingController(text: tripName),
                onChanged: (value) => tripName = value,
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: const Text('Enable Notifications'),
                value: enableNotifications,
                onChanged: (value) {
                  setState(() => enableNotifications = value);
                },
              ),
              if (enableNotifications) ...[
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  value: notificationMinutes,
                  decoration: const InputDecoration(
                    labelText: 'Notify before departure',
                    border: OutlineInputBorder(),
                  ),
                  items: [5, 10, 15, 20, 30]
                      .map(
                        (min) => DropdownMenuItem(
                          value: min,
                          child: Text('$min minutes'),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => notificationMinutes = value);
                    }
                  },
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(context);
                final success = await savedTripsProvider.saveTrip(
                  fromStation: tripProvider.fromStation!,
                  toStation: tripProvider.toStation!,
                  customName: tripName,
                  enableNotifications: enableNotifications,
                  notificationMinutes: enableNotifications
                      ? notificationMinutes
                      : null,
                );

                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        success
                            ? 'Trip saved successfully!'
                            : 'Failed to save trip',
                      ),
                      backgroundColor: success ? Colors.green : Colors.red,
                    ),
                  );
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTripList(TripProvider tripProvider) {
    if (tripProvider.error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 16),
              Text(
                'Error loading trips',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                tripProvider.error!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => tripProvider.refreshTrips(),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (tripProvider.trips.isEmpty && !tripProvider.isLoading) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                tripProvider.hasSearched ? Icons.search_off : Icons.train,
                size: 48, 
                color: Colors.grey[400]
              ),
              const SizedBox(height: 16),
              Text(
                tripProvider.hasSearched 
                  ? 'No trips found between these stations'
                  : 'Select stations and search for trips',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.grey[600]
                ),
                textAlign: TextAlign.center,
              ),
              if (tripProvider.hasSearched) ...[
                const SizedBox(height: 8),
                Text(
                  'Try selecting different stations or check back later',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey[500]
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      );
    }

    return TripList(
      trips: tripProvider.trips,
      isLoading: tripProvider.isLoading,
      onRefresh: tripProvider.refreshTrips,
    );
  }
}
