import 'package:flutter/material.dart';

import '../../models/study_group.dart';
import '../../services/group_service.dart';
import 'study_timer_screen.dart';

class TimerGroupsScreen extends StatefulWidget {
  const TimerGroupsScreen({super.key});

  @override
  State<TimerGroupsScreen> createState() => _TimerGroupsScreenState();
}

class _TimerGroupsScreenState extends State<TimerGroupsScreen> {
  final _groupService = GroupService();

  late final Stream<List<StudyGroup>> _groupsStream;

  @override
  void initState() {
    super.initState();
    _groupsStream = _groupService.watchMyGroups();
  }

  @override
  Widget build(BuildContext context) {
    final userId = _groupService.currentUserId;

    return Scaffold(
      appBar: AppBar(title: const Text('Focus Timer')),
      body: StreamBuilder<List<StudyGroup>>(
        stream: _groupsStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Unable to load study groups.'));
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final groups =
              snapshot.data!
                  .where(
                    (group) =>
                        group.hasValidMembership && group.isMember(userId),
                  )
                  .toList()
                ..sort((a, b) => a.name.compareTo(b.name));

          if (groups.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Join a study group to use its '
                  'synchronized focus timer.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'Select a Study Group',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Study together using a shared, '
                'synchronized focus timer.',
              ),
              const SizedBox(height: 20),
              ...groups.map(
                (group) => Card(
                  child: ListTile(
                    leading: const Icon(
                      Icons.timer_outlined,
                      color: Color(0xFF0039A6),
                      size: 32,
                    ),
                    title: Text(group.name),
                    subtitle: Text(
                      '${group.courseCode}\n'
                      '${group.isOwner(userId) ? 'Group owner' : 'Group member'}',
                    ),
                    isThreeLine: true,
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => StudyTimerScreen(
                            groupId: group.id,
                            groupName: group.name,
                            isOwner: group.isOwner(userId),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
