import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/study_room.dart';
import '../../services/room_service.dart';
import '../../services/occupancy_service.dart';
import '../../app/app_theme.dart';
import '../../services/analytics_service.dart';

class RoomDetailsScreen extends StatefulWidget {
  final String roomId;

  const RoomDetailsScreen({super.key, required this.roomId});

  @override
  State<RoomDetailsScreen> createState() => _RoomDetailsScreenState();
}

class _RoomDetailsScreenState extends State<RoomDetailsScreen> {
  late final Stream<StudyRoom?> _roomStream;

  Timer? _timer;

  final OccupancyService _occupancyService = OccupancyService();

  late final Future<bool> _operatorFuture;

  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();

    bool hasLoggedView = false;

    _roomStream = RoomService().watchRoom(widget.roomId).map((room) {
      if (room != null && !hasLoggedView) {
        hasLoggedView = true;

        unawaited(AnalyticsService.instance.logRoomView());
      }

      return room;
    });

    _operatorFuture = _occupancyService.isOperator();

    _timer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // Update room occupancy using Firestore transaction.
  Future<void> _changeOccupancy(int change) async {
    if (_isUpdating) return;

    setState(() => _isUpdating = true);

    try {
      await _occupancyService.updateOccupancy(widget.roomId, change);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Occupancy updated successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isUpdating = false);
      }
    }
  }

  // Return a color based on the room status.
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

  // Operator controls are visible only to authorized users.
  Widget _buildOperatorControls(StudyRoom room) {
    return FutureBuilder<bool>(
      future: _operatorFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text('Unable to verify operator permissions.');
        }

        if (snapshot.data != true) {
          return const SizedBox.shrink();
        }

        final fresh =
            room.status == 'Available' ||
            room.status == 'Almost Full' ||
            room.status == 'Full';

        final canAdd =
            fresh &&
            room.occupied != null &&
            room.occupied! < room.capacity &&
            !_isUpdating;

        final canRemove =
            fresh &&
            room.occupied != null &&
            room.occupied! > 0 &&
            !_isUpdating;

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.admin_panel_settings, color: AppTheme.primary),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Operator Controls',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text('Manage simulated room occupancy.'),
                const SizedBox(height: 20),

                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: canRemove
                            ? () => _changeOccupancy(-1)
                            : null,
                        icon: const Icon(Icons.remove),
                        label: const Text('Remove'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: canAdd ? () => _changeOccupancy(1) : null,
                        icon: const Icon(Icons.add),
                        label: const Text('Add'),
                      ),
                    ),
                  ],
                ),

                if (_isUpdating) ...[
                  const SizedBox(height: 16),
                  const LinearProgressIndicator(),
                ],

                if (!fresh) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Occupancy must be verified before updating.',
                    style: TextStyle(color: Colors.orange),
                  ),
                ],

                const SizedBox(height: 12),
                const Text(
                  'Authorized operators only',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Room Details')),
      body: StreamBuilder<StudyRoom?>(
        stream: _roomStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Unable to load room details.'));
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final room = snapshot.data;

          if (room == null) {
            return const Center(child: Text('Study room not found.'));
          }

          final status = room.status;

          final fresh =
              status == 'Available' ||
              status == 'Almost Full' ||
              status == 'Full';

          final statusColor = _statusColor(status);

          final progress = fresh && room.occupied != null && room.capacity > 0
              ? (room.occupied! / room.capacity).clamp(0.0, 1.0).toDouble()
              : 0.0;

          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const Icon(Icons.meeting_room, size: 90, color: AppTheme.primary),

              const SizedBox(height: 20),

              Text(
                room.name,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 8),

              Text(room.location, textAlign: TextAlign.center),

              const SizedBox(height: 24),

              const Text(
                'Demonstration room — simulated occupancy',
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 16),

              // Occupancy summary card.
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Text(
                        status,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: statusColor,
                        ),
                      ),

                      const SizedBox(height: 12),

                      Text(
                        fresh
                            ? '${room.occupied} / ${room.capacity}'
                            : 'Unconfirmed',
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 16),

                      if (fresh)
                        LinearProgressIndicator(
                          value: progress,
                          minHeight: 10,
                          color: statusColor,
                          backgroundColor: Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(8),
                        ),

                      const SizedBox(height: 12),

                      Text(
                        fresh
                            ? '${room.availableSeats} seats available'
                            : 'Occupancy information unavailable',
                        style: TextStyle(fontSize: 16, color: statusColor),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Room information.
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.info_outline),
                      title: const Text('Room status'),
                      subtitle: Text(
                        status,
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),

                    ListTile(
                      leading: const Icon(Icons.groups),
                      title: const Text('Total capacity'),
                      subtitle: Text('${room.capacity} seats'),
                    ),

                    ListTile(
                      leading: const Icon(Icons.person),
                      title: const Text('Current occupancy'),
                      subtitle: Text(
                        fresh ? '${room.occupied} people' : 'Unconfirmed',
                      ),
                    ),

                    ListTile(
                      leading: const Icon(Icons.event_seat),
                      title: const Text('Available seats'),
                      subtitle: Text(
                        fresh ? '${room.availableSeats}' : 'Unconfirmed',
                      ),
                    ),

                    ListTile(
                      leading: const Icon(Icons.update),
                      title: const Text('Last updated'),
                      subtitle: Text(
                        room.updatedAt?.toLocal().toString() ?? 'Unknown',
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Authorized operator controls.
              _buildOperatorControls(room),

              const SizedBox(height: 24),

              // Room amenities.
              const Text(
                'Room Amenities',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 12),

              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: room.amenities
                    .map(
                      (amenity) => Chip(
                        avatar: const Icon(Icons.check_circle_outline),
                        label: Text(amenity),
                      ),
                    )
                    .toList(),
              ),

              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }
}
