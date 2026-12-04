import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/study_room.dart';
import '../../services/room_service.dart';
import '../../app/app_theme.dart';
import 'room_details_screen.dart';

class StudyRoomsScreen extends StatefulWidget {
  const StudyRoomsScreen({super.key});

  @override
  State<StudyRoomsScreen> createState() => _StudyRoomsScreenState();
}

class _StudyRoomsScreenState extends State<StudyRoomsScreen> {
  final RoomService _roomService = RoomService();
  final TextEditingController _searchController = TextEditingController();

  late final Stream<List<StudyRoom>> _roomsStream;
  Timer? _refreshTimer;

  String _search = '';
  String _amenity = 'All';
  int _minimumCapacity = 0;
  bool _availableOnly = false;

  @override
  void initState() {
    super.initState();

    _roomsStream = _roomService.watchRooms();

    _refreshTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Available':
        return Colors.green;
      case 'Almost Full':
        return Colors.orange;
      case 'Full':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  List<StudyRoom> _filterRooms(List<StudyRoom> rooms) {
    return rooms.where((room) {
      final query = _search.toLowerCase();

      final matchesSearch =
          room.name.toLowerCase().contains(query) ||
          room.location.toLowerCase().contains(query);

      final matchesCapacity = room.capacity >= _minimumCapacity;

      final matchesAmenity =
          _amenity == 'All' || room.amenities.contains(_amenity);

      final matchesAvailability =
          !_availableOnly ||
          room.status == 'Available' ||
          room.status == 'Almost Full';

      return matchesSearch &&
          matchesCapacity &&
          matchesAmenity &&
          matchesAvailability;
    }).toList();
  }

  Widget _buildRoomCard(StudyRoom room) {
    final status = room.status;
    final color = _statusColor(status);

    final fresh =
        status == 'Available' || status == 'Almost Full' || status == 'Full';

    final progress = fresh && room.availableSeats != null
        ? room.occupied! / room.capacity
        : 0.0;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => RoomDetailsScreen(roomId: room.id),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: AppTheme.primary,
                    child: Icon(
                      Icons.meeting_room_outlined,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          room.name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(room.location),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    status,
                    style: TextStyle(color: color, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    fresh
                        ? '${room.occupied}/${room.capacity} occupied'
                        : 'Occupancy unconfirmed',
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (fresh)
                LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  color: color,
                  backgroundColor: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(8),
                ),
              const SizedBox(height: 12),
              Text(
                fresh
                    ? '${room.availableSeats} seats available'
                    : 'Capacity: ${room.capacity}',
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: room.amenities
                    .map((amenity) => Chip(label: Text(amenity)))
                    .toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Study Rooms')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Find your study space',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text('Demo campus rooms with live database updates'),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _searchController,
                    decoration: const InputDecoration(
                      labelText: 'Search study rooms',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (value) {
                      setState(() => _search = value);
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          initialValue: _minimumCapacity,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Min. capacity',
                          ),
                          items: [0, 4, 6, 8, 10]
                              .map(
                                (value) => DropdownMenuItem(
                                  value: value,
                                  child: Text(
                                    value == 0 ? 'Any' : '$value+ seats',
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            setState(() {
                              _minimumCapacity = value ?? 0;
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _amenity,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Amenity',
                          ),
                          items:
                              [
                                'All',
                                'Wi-Fi',
                                'Whiteboard',
                                'Projector',
                                'Power outlets',
                              ].map((value) {
                                return DropdownMenuItem(
                                  value: value,
                                  child: Text(
                                    value,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                );
                              }).toList(),
                          onChanged: (value) {
                            setState(() {
                              _amenity = value ?? 'All';
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Available rooms only'),
                    value: _availableOnly,
                    onChanged: (value) {
                      setState(() => _availableOnly = value);
                    },
                  ),
                ],
              ),
            ),
            Expanded(
              child: StreamBuilder<List<StudyRoom>>(
                stream: _roomsStream,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Center(
                      child: Text('Unable to load study rooms.'),
                    );
                  }

                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final rooms = _filterRooms(snapshot.data!);

                  if (rooms.isEmpty) {
                    return const Center(
                      child: Text('No matching study rooms found.'),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: rooms.length,
                    itemBuilder: (context, index) {
                      return _buildRoomCard(rooms[index]);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
