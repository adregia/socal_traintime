import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/trip.dart';

class TripList extends StatelessWidget {
  final List<Trip> trips;
  final bool isLoading;
  final VoidCallback? onRefresh;

  const TripList({
    super.key,
    required this.trips,
    required this.isLoading,
    this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: () async {
        if (onRefresh != null) {
          onRefresh!();
        }
      },
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: trips.length,
        itemBuilder: (context, index) {
          final trip = trips[index];
          return TripCard(trip: trip);
        },
      ),
    );
  }
}

class TripCard extends StatelessWidget {
  final Trip trip;

  const TripCard({super.key, required this.trip});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisSize: MainAxisSize.max,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(flex: 2, child: _buildTimeSection()),
                Flexible(flex: 2, child: _buildRouteInfo()),
                Expanded(flex: 2, child: _buildDelayInfo()),
              ],
            ),
            const SizedBox(height: 12),
            _buildTripDetails(),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Show actual time if available, otherwise scheduled time
        Text(
          DateFormat(
            'h:mm a',
          ).format(trip.actualDeparture ?? trip.scheduledDeparture),
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        // Show scheduled time if different from actual
        if (trip.actualDeparture != null &&
            trip.actualDeparture != trip.scheduledDeparture)
          Text(
            'Sched: ${DateFormat('h:mm a').format(trip.scheduledDeparture)}',
            style: TextStyle(
              fontSize: 10,
              color: Colors.grey[500],
              decoration: TextDecoration.lineThrough,
            ),
          ),
        const SizedBox(height: 4),
        Text(
          '${trip.duration.inMinutes} min',
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
      ],
    );
  }

  Widget _buildRouteInfo() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: Color(int.parse(trip.routeColor.replaceFirst('#', '0xFF'))),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        trip.routeName,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
        overflow: TextOverflow.ellipsis,
        maxLines: 1,
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildDelayInfo() {
    Color statusColor;
    switch (trip.status) {
      case TripStatus.scheduled:
        statusColor = Colors.grey;
        break;
      case TripStatus.onTime:
        statusColor = Colors.green;
        break;
      case TripStatus.delayed:
        statusColor = Colors.orange;
        break;
      case TripStatus.cancelled:
        statusColor = Colors.red;
        break;
      case TripStatus.boarding:
        statusColor = Colors.blue;
        break;
      case TripStatus.departed:
        statusColor = Colors.grey;
        break;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Container(
          constraints: const BoxConstraints(
            minWidth: 70,
          ), // Ensure consistent minimum width
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            trip.delayText,
            style: TextStyle(
              color: statusColor,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
          ),
        ),
        if (trip.isRealTimeAvailable)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.radar, size: 10, color: Colors.grey[600]),
                const SizedBox(width: 2),
                Text(
                  'Live',
                  style: TextStyle(fontSize: 8, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildTripDetails() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                trip.fromStation.name,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                trip.actualDeparture != null
                    ? 'Depart ${DateFormat('h:mm a').format(trip.actualDeparture!)}'
                    : 'Depart ${DateFormat('h:mm a').format(trip.scheduledDeparture)}',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Icon(Icons.arrow_forward, color: Colors.grey[400], size: 16),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                trip.toStation.name,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
              ),
              const SizedBox(height: 4),
              Text(
                trip.actualArrival != null
                    ? 'Arrive ${DateFormat('h:mm a').format(trip.actualArrival!)}'
                    : 'Arrive ${DateFormat('h:mm a').format(trip.scheduledArrival)}',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                textAlign: TextAlign.right,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

