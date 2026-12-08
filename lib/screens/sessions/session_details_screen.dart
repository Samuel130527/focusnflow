import 'package:flutter/material.dart';

import '../../models/study_session.dart';
import '../../services/session_service.dart';

class SessionDetailsScreen extends StatefulWidget {
  final String groupId;
  final String sessionId;

  const SessionDetailsScreen({
    super.key,
    required this.groupId,
    required this.sessionId,
  });

  @override
  State<SessionDetailsScreen> createState() => _SessionDetailsScreenState();
}

class _SessionDetailsScreenState extends State<SessionDetailsScreen> {
  final _sessionService = SessionService();

  static const Color _primaryColor = Color(0xFF0039A6);

  late final Stream<StudySession?> _sessionStream;

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();

    _sessionStream = _sessionService.watchSession(
      widget.groupId,
      widget.sessionId,
    );
  }

  String _formatDate(DateTime date) {
    return '${date.month}/${date.day}/${date.year}';
  }

  String _formatTime(DateTime date) {
    return TimeOfDay.fromDateTime(date).format(context);
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _performAction(
    Future<void> Function() action,
    String successMessage,
  ) async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    try {
      await action();
      _showMessage(successMessage);
    } catch (error) {
      _showMessage(error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _respond(StudySession session, bool accept) async {
    await _performAction(
      () => _sessionService.respondToSession(
        groupId: widget.groupId,
        sessionId: widget.sessionId,
        accept: accept,
        expectedRevision: session.revision,
      ),
      accept ? 'Session invitation accepted.' : 'Session invitation declined.',
    );
  }

  Future<void> _cancelSession(StudySession session) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel study session?'),
        content: const Text(
          'This session will be cancelled for all '
          'invited participants.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep Session'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Cancel Session',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    await _performAction(
      () => _sessionService.cancelSession(
        groupId: widget.groupId,
        sessionId: widget.sessionId,
      ),
      'Study session cancelled.',
    );
  }

  Future<void> _reviseSession(StudySession session) async {
    final now = DateTime.now();

    final today = DateTime(now.year, now.month, now.day);

    final lastDate = now.add(const Duration(days: 365));

    final initialDate = session.startTime.isAfter(lastDate)
        ? lastDate
        : session.startTime.isBefore(today)
        ? today
        : session.startTime;

    final selectedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: today,
      lastDate: lastDate,
    );

    if (selectedDate == null || !mounted) return;

    final selectedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(session.startTime),
    );

    if (selectedTime == null || !mounted) return;

    final newStart = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
      selectedTime.hour,
      selectedTime.minute,
    );

    final newEnd = newStart.add(session.duration);

    if (!newStart.isAfter(DateTime.now())) {
      _showMessage('Please select a future date and time.');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm revised session'),
        content: Text(
          'New date: ${_formatDate(newStart)}\n'
          'Start: ${_formatTime(newStart)}\n'
          'End: ${_formatDate(newEnd)} '
          '${_formatTime(newEnd)}\n\n'
          'Previous invitation responses will be reset.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Back'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Confirm Revision'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    await _performAction(
      () => _sessionService.reviseSession(
        groupId: widget.groupId,
        sessionId: widget.sessionId,
        title: session.title,
        description: session.description,
        location: session.location,
        startTime: newStart,
        endTime: newEnd,
        expectedRevision: session.revision,
      ),
      'Session revised. Participants must respond again.',
    );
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

  Widget _informationRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Icon(icon, color: _primaryColor),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildParticipant(
    StudySession session,
    String participantId,
    int index,
    String currentUserId,
  ) {
    String name;

    if (participantId == currentUserId) {
      name = session.isOrganizer(participantId) ? 'You (Organizer)' : 'You';
    } else if (session.isOrganizer(participantId)) {
      name = 'Organizer';
    } else {
      name = 'Participant ${index + 1}';
    }

    String response;
    Color color;
    IconData icon;

    if (session.hasAccepted(participantId)) {
      response = 'Accepted';
      color = Colors.green;
      icon = Icons.check_circle;
    } else if (session.hasDeclined(participantId)) {
      response = 'Declined';
      color = Colors.red;
      icon = Icons.cancel;
    } else {
      response = 'Pending';
      color = Colors.orange.shade800;
      icon = Icons.schedule;
    }

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const CircleAvatar(child: Icon(Icons.person_outline)),
      title: Text(name),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 5),
          Text(
            response,
            style: TextStyle(color: color, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _buildActions(StudySession session, String userId) {
    if (!session.isUpcoming) {
      return const Text(
        'This session is no longer open for changes.',
        style: TextStyle(color: Colors.black54),
      );
    }

    if (session.isOrganizer(userId)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ElevatedButton.icon(
            onPressed: _isLoading ? null : () => _reviseSession(session),
            icon: const Icon(Icons.edit_calendar),
            label: const Text('Revise Session'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _isLoading ? null : () => _cancelSession(session),
            icon: const Icon(Icons.event_busy),
            label: const Text('Cancel Session'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.red,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ],
      );
    }

    if (!session.isParticipant(userId)) {
      return const Text('You were not invited to this session.');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton.icon(
          onPressed: _isLoading || session.hasAccepted(userId)
              ? null
              : () => _respond(session, true),
          icon: const Icon(Icons.check_circle_outline),
          label: Text(
            session.hasAccepted(userId)
                ? 'Invitation Accepted'
                : 'Accept Invitation',
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green.shade700,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _isLoading || session.hasDeclined(userId)
              ? null
              : () => _respond(session, false),
          icon: const Icon(Icons.close),
          label: Text(
            session.hasDeclined(userId)
                ? 'Invitation Declined'
                : 'Decline Invitation',
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.red,
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
        ),
      ],
    );
  }

  Widget _buildDetails(StudySession session) {
    final userId = _sessionService.currentUserId;

    final total = session.participantIds.length;
    final accepted = session.acceptedIds.length;

    final progress = total == 0
        ? 0.0
        : (accepted / total).clamp(0.0, 1.0).toDouble();

    final statusColor = _statusColor(session);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          session.title,
          style: const TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.bold,
            color: _primaryColor,
          ),
        ),

        const SizedBox(height: 12),

        Wrap(
          spacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Chip(
              label: Text(
                _statusLabel(session),
                style: TextStyle(color: statusColor),
              ),
              backgroundColor: statusColor.withValues(alpha: 0.12),
            ),
            Text('Revision ${session.revision}'),
          ],
        ),

        const SizedBox(height: 16),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _informationRow(
                  Icons.calendar_today,
                  'Session date',
                  _formatDate(session.startTime),
                ),
                _informationRow(
                  Icons.access_time,
                  'Session time',
                  '${_formatTime(session.startTime)} – '
                      '${_formatTime(session.endTime)}',
                ),
                _informationRow(
                  Icons.event_available,
                  'End date',
                  _formatDate(session.endTime),
                ),
                _informationRow(
                  Icons.timer_outlined,
                  'Duration',
                  '${session.durationMinutes} minutes',
                ),
                _informationRow(
                  Icons.location_on_outlined,
                  'Location',
                  session.location,
                ),
              ],
            ),
          ),
        ),

        if (session.description.isNotEmpty) ...[
          const SizedBox(height: 20),
          const Text(
            'Description',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(session.description),
        ],

        const SizedBox(height: 24),

        const Text(
          'Participant responses',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 8),

        for (int i = 0; i < session.participantIds.length; i++)
          _buildParticipant(session, session.participantIds[i], i, userId),

        const SizedBox(height: 16),

        LinearProgressIndicator(
          value: progress,
          minHeight: 8,
          borderRadius: BorderRadius.circular(8),
          backgroundColor: Colors.grey.shade200,
          color: session.isConfirmed ? Colors.green : _primaryColor,
        ),

        const SizedBox(height: 10),

        Text('$accepted of $total participants accepted'),

        const SizedBox(height: 6),

        Text(
          '${session.pendingCount} pending • '
          '${session.declinedIds.length} declined',
          style: const TextStyle(color: Colors.black54),
        ),

        const SizedBox(height: 24),
        const Divider(),
        const SizedBox(height: 16),

        if (_isLoading) ...[
          const Center(child: CircularProgressIndicator()),
          const SizedBox(height: 16),
        ],

        _buildActions(session, userId),

        const SizedBox(height: 24),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Session Details')),
      body: SafeArea(
        child: StreamBuilder<StudySession?>(
          stream: _sessionStream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    'Unable to access this session. '
                    'Check your group membership '
                    'and internet connection.',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final session = snapshot.data;

            if (session == null) {
              return const Center(child: Text('Session not found.'));
            }

            return _buildDetails(session);
          },
        ),
      ),
    );
  }
}
