import 'package:flutter/material.dart';
import '../models/station.dart';

class StationSelector extends StatelessWidget {
  final String label;
  final Station? station;
  final Function(Station?) onStationSelected;
  final List<Station> stations;

  const StationSelector({
    super.key,
    required this.label,
    required this.station,
    required this.onStationSelected,
    required this.stations,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _showStationPicker(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: label == 'From' ? Colors.green : Colors.red,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    station?.name ?? 'Select station',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.keyboard_arrow_down,
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
            ),
          ],
        ),
      ),
    );
  }

  void _showStationPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => _StationPickerModal(
        label: label,
        stations: stations,
        currentStation: station,
        onStationSelected: (selectedStation) {
          onStationSelected(selectedStation);
          Navigator.pop(context);
        },
      ),
    );
  }
}

class _StationPickerModal extends StatefulWidget {
  final String label;
  final List<Station> stations;
  final Station? currentStation;
  final Function(Station) onStationSelected;

  const _StationPickerModal({
    required this.label,
    required this.stations,
    required this.currentStation,
    required this.onStationSelected,
  });

  @override
  State<_StationPickerModal> createState() => _StationPickerModalState();
}

class _StationPickerModalState extends State<_StationPickerModal> {
  late TextEditingController _searchController;
  List<Station> _filteredStations = [];

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _filteredStations = widget.stations;
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {
      _filteredStations = widget.stations
          .where(
            (station) =>
                station.name.toLowerCase().contains(
                  _searchController.text.toLowerCase(),
                ) ||
                station.code.toLowerCase().contains(
                  _searchController.text.toLowerCase(),
                ),
          )
          .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: Colors.grey, width: 0.5),
              ),
            ),
            child: Column(
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Text(
                      'Select ${widget.label} Station',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search stations...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF0066CC)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _filteredStations.length,
              itemBuilder: (context, index) {
                final station = _filteredStations[index];
                final isSelected = station == widget.currentStation;

                return ListTile(
                  title: Text(
                    station.name,
                    style: TextStyle(
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.normal,
                      color: isSelected ? const Color(0xFF0066CC) : null,
                    ),
                  ),
                  subtitle: Text(
                    '${station.code} • ${station.lines.join(", ")}',
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  ),
                  trailing: isSelected
                      ? const Icon(Icons.check, color: Color(0xFF0066CC))
                      : null,
                  onTap: () => widget.onStationSelected(station),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
