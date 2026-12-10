import 'dart:async';

import 'package:flutter/material.dart';

import '../../services/my_schedule_service.dart';
import '../sessions/session_details_screen.dart';

class MyScheduleScreen extends StatefulWidget {
  const MyScheduleScreen({super.key});

  @override
  State<MyScheduleScreen> createState() => _MyScheduleScreenState();
}

class _MyScheduleScreenState extends State<MyScheduleScreen> {
  final _service = MyScheduleService();

  late final Stream<List<ScheduledSession>> _scheduleStream;

  Timer? _refreshTimer;

  String _filter = 'Upcoming';

  final _filters = [
    'All',
    'Upcoming',
    'Accepted',
    'Pending',
    'Past',
    'Cancelled',
  ];

  @override
  void initState() {
    super.initState();

    _scheduleStream = _service.watchMySchedule();

    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  String _formatDate(DateTime value) {
    return MaterialLocalizations.of(context).formatFullDate(value);
  }

  String _formatTime(DateTime value) {
    return TimeOfDay.fromDateTime(value).format(context);
  }

  bool _matchesFilter(ScheduledSession item) {
    final session = item.session;
    final userId = _service.currentUserId;
    final now = DateTime.now();

    switch (_filter) {
      case 'Upcoming':
        return !session.isCancelled &&
            !session.isCompleted &&
            session.endTime.isAfter(now);

      case 'Accepted':
        return !session.isCancelled &&
            !session.isCompleted &&
            session.endTime.isAfter(now) &&
            session.hasAccepted(userId);

      case 'Pending':
        return !session.isCancelled &&
            !session.isCompleted &&
            session.startTime.isAfter(now) &&
            session.hasPendingResponse(userId);

      case 'Past':
        return !session.isCancelled &&
            (session.isCompleted || !session.endTime.isAfter(now));

      case 'Cancelled':
        return session.isCancelled;

      default:
        return true;
    }
  }

  String _responseLabel(ScheduledSession item) {
    final session = item.session;
    final userId = _service.currentUserId;

    if (session.isCancelled) {
      return 'Cancelled';
    }

    if (session.hasAccepted(userId)) {
      return 'Accepted';
    }

    if (session.hasDeclined(userId)) {
      return 'Declined';
    }

    return 'Pending response';
  }

  Color _responseColor(ScheduledSession item) {
    final label = _responseLabel(item);

    switch (label) {
      case 'Accepted':
        return Colors.green;

      case 'Declined':
      case 'Cancelled':
        return Colors.red;

      default:
        return Colors.orange;
    }
  }

  Widget _summary(List<ScheduledSession> sessions) {
    final now = DateTime.now();
    final userId = _service.currentUserId;

    final upcoming = sessions.where(
      (item) =>
          !item.session.isCancelled &&
          !item.session.isCompleted &&
          item.session.endTime.isAfter(now),
    );

    final accepted = upcoming.where((item) => item.session.hasAccepted(userId));

    final pending = upcoming.where(
      (item) =>
          item.session.startTime.isAfter(now) &&
          item.session.hasPendingResponse(userId),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            _summaryItem('Upcoming', upcoming.length),
            _summaryItem('Accepted', accepted.length),
            _summaryItem('Pending', pending.length),
          ],
        ),
      ),
    );
  }

  Widget _summaryItem(String label, int count) {
    return Expanded(
      child: Column(
        children: [
          Text(
            '$count',
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0039A6),
            ),
          ),
          const SizedBox(height: 4),
          Text(label),
        ],
      ),
    );
  }

  Widget _sessionCard(ScheduledSession item) {
    final session = item.session;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.calendar_month, color: Color(0xFF0039A6)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    session.title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              '${item.group.name} • '
              '${item.group.courseCode}',
            ),
            const SizedBox(height: 8),
            Text(_formatDate(session.startTime)),
            Text(
              '${_formatTime(session.startTime)} – '
              '${_formatTime(session.endTime)}',
            ),
            const SizedBox(height: 6),
            Text('Location: ${session.location}'),
            const SizedBox(height: 10),
            Text('Session status: ${session.status}'),
            Text(
              'Your response: ${_responseLabel(item)}',
              style: TextStyle(
                color: _responseColor(item),
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SessionDetailsScreen(
                        groupId: item.group.id,
                        sessionId: session.id,
                      ),
                    ),
                  );
                },
                child: const Text('View Session'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Schedule')),
      body: StreamBuilder<List<ScheduledSession>>(
        stream: _scheduleStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'Unable to load your schedule. '
                  'Please reopen this screen.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final sessions = snapshot.data!;

          final filtered = sessions.where(_matchesFilter).toList();

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 850),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const Text(
                    'Your Study Schedule',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Manage sessions and invitations '
                    'across your study groups.',
                  ),
                  const SizedBox(height: 16),
                  _summary(sessions),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _filters
                        .map(
                          (filter) => ChoiceChip(
                            label: Text(filter),
                            selected: _filter == filter,
                            onSelected: (_) {
                              setState(() {
                                _filter = filter;
                              });
                            },
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 20),
                  if (filtered.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(30),
                      child: Text(
                        'No matching study sessions.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ...filtered.map(_sessionCard),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
