import 'package:flutter/material.dart';

import '../../models/study_session.dart';
import '../../services/session_service.dart';
import 'create_session_screen.dart';
import 'session_details_screen.dart';

class StudySessionsScreen extends StatefulWidget {
  final String groupId;
  final String groupName;

  const StudySessionsScreen({
    super.key,
    required this.groupId,
    required this.groupName,
  });

  @override
  State<StudySessionsScreen> createState() => _StudySessionsScreenState();
}

class _StudySessionsScreenState extends State<StudySessionsScreen> {
  final _sessionService = SessionService();

  static const Color _primaryColor = Color(0xFF0039A6);

  late final Stream<List<StudySession>> _sessionsStream;

  String _selectedFilter = 'All sessions';

  @override
  void initState() {
    super.initState();

    _sessionsStream = _sessionService.watchSessions(widget.groupId);
  }

  String _formatDate(DateTime date) {
    return '${date.month}/${date.day}/${date.year}';
  }

  String _formatTime(DateTime date) {
    return TimeOfDay.fromDateTime(date).format(context);
  }

  String _statusLabel(StudySession session) {
    if (session.isCancelled) return 'Cancelled';

    if (session.isCompleted) return 'Completed';

    if (!session.endTime.isAfter(DateTime.now())) {
      return 'Past';
    }

    if (session.isConfirmed) return 'Confirmed';

    return 'Proposed';
  }

  Color _statusColor(StudySession session) {
    switch (_statusLabel(session)) {
      case 'Confirmed':
        return Colors.green;

      case 'Cancelled':
        return Colors.red;

      case 'Completed':
      case 'Past':
        return Colors.grey;

      default:
        return Colors.orange.shade800;
    }
  }

  List<StudySession> _filterSessions(List<StudySession> sessions) {
    switch (_selectedFilter) {
      case 'Upcoming':
        return sessions.where((session) => session.isUpcoming).toList();

      case 'Confirmed':
        return sessions
            .where((session) => session.isConfirmed && session.isUpcoming)
            .toList();

      case 'Cancelled':
        return sessions.where((session) => session.isCancelled).toList();

      default:
        return sessions;
    }
  }

  Future<void> _openCreateSession() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreateSessionScreen(
          groupId: widget.groupId,
          groupName: widget.groupName,
        ),
      ),
    );
  }

  void _openSessionDetails(StudySession session) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SessionDetailsScreen(
          groupId: widget.groupId,
          sessionId: session.id,
        ),
      ),
    );
  }

  Widget _buildFilter(String filter) {
    return ChoiceChip(
      label: Text(filter),
      selected: _selectedFilter == filter,
      selectedColor: _primaryColor,
      labelStyle: TextStyle(
        color: _selectedFilter == filter ? Colors.white : Colors.black87,
      ),
      onSelected: (_) {
        setState(() {
          _selectedFilter = filter;
        });
      },
    );
  }

  Widget _buildInformationRow(IconData icon, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 19, color: Colors.black54),
          const SizedBox(width: 10),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 14))),
        ],
      ),
    );
  }

  Widget _buildSessionCard(StudySession session) {
    final userId = _sessionService.currentUserId;

    final acceptedCount = session.acceptedIds.length;
    final totalParticipants = session.participantIds.length;

    final progress = totalParticipants == 0
        ? 0.0
        : (acceptedCount / totalParticipants).clamp(0.0, 1.0).toDouble();

    final statusColor = _statusColor(session);

    String responseLabel;

    if (session.isOrganizer(userId)) {
      responseLabel = 'You are the organizer';
    } else if (session.hasAccepted(userId)) {
      responseLabel = 'You accepted this session';
    } else if (session.hasDeclined(userId)) {
      responseLabel = 'You declined this session';
    } else if (session.hasPendingResponse(userId)) {
      responseLabel = 'Your response is pending';
    } else {
      responseLabel = 'You were not invited';
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    session.title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _statusLabel(session),
                    style: TextStyle(
                      color: statusColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            _buildInformationRow(
              Icons.calendar_today,
              _formatDate(session.startTime),
            ),

            _buildInformationRow(
              Icons.access_time,
              '${_formatTime(session.startTime)} – '
              '${_formatTime(session.endTime)}',
            ),

            _buildInformationRow(
              Icons.timer_outlined,
              '${session.durationMinutes} minutes',
            ),

            _buildInformationRow(Icons.location_on_outlined, session.location),

            if (session.description.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                session.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.black54),
              ),
            ],

            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 8),

            Text(
              '$acceptedCount of $totalParticipants '
              'participants accepted',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),

            const SizedBox(height: 10),

            LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              borderRadius: BorderRadius.circular(8),
              backgroundColor: Colors.grey.shade200,
              color: session.isConfirmed ? Colors.green : _primaryColor,
            ),

            const SizedBox(height: 10),

            Text(
              '${session.pendingCount} pending • '
              '${session.declinedIds.length} declined',
              style: const TextStyle(fontSize: 13, color: Colors.black54),
            ),

            const SizedBox(height: 10),

            Text(
              responseLabel,
              style: const TextStyle(
                color: _primaryColor,
                fontWeight: FontWeight.w500,
              ),
            ),

            const SizedBox(height: 12),

            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _openSessionDetails(session),
                icon: const Icon(Icons.event_note),
                label: const Text('View Session Details'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _primaryColor,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.event_busy, size: 65, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            const Text(
              'No study sessions found',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              _selectedFilter == 'All sessions'
                  ? 'Schedule your first study session.'
                  : 'No sessions match this filter.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Study Sessions')),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Group Study Sessions',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: _primaryColor,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    widget.groupName,
                    style: const TextStyle(fontSize: 16, color: Colors.black54),
                  ),

                  const SizedBox(height: 20),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _openCreateSession,
                      icon: const Icon(Icons.add),
                      label: const Text('Schedule New Session'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildFilter('All sessions'),
                        const SizedBox(width: 8),
                        _buildFilter('Upcoming'),
                        const SizedBox(width: 8),
                        _buildFilter('Confirmed'),
                        const SizedBox(width: 8),
                        _buildFilter('Cancelled'),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: StreamBuilder<List<StudySession>>(
                stream: _sessionsStream,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Text(
                          'Unable to load study sessions. '
                          'Check your connection and '
                          'group membership.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }

                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final sessions = _filterSessions(snapshot.data ?? []);

                  if (sessions.isEmpty) {
                    return _buildEmptyState();
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.all(20),
                    itemCount: sessions.length,
                    itemBuilder: (context, index) {
                      return _buildSessionCard(sessions[index]);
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
