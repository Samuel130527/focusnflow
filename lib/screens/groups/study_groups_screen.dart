import 'package:flutter/material.dart';

import '../../app/app_theme.dart';
import '../../models/study_group.dart';
import '../../services/group_service.dart';
import 'create_group_screen.dart';
import 'group_details_screen.dart';

class StudyGroupsScreen extends StatefulWidget {
  const StudyGroupsScreen({super.key});

  @override
  State<StudyGroupsScreen> createState() => _StudyGroupsScreenState();
}

class _StudyGroupsScreenState extends State<StudyGroupsScreen> {
  final GroupService _groupService = GroupService();

  final TextEditingController _searchController = TextEditingController();

  late final Stream<List<StudyGroup>> _groupsStream;
  late final Stream<List<StudyGroup>> _myGroupsStream;

  String _searchQuery = '';
  bool _showMyGroups = false;
  bool _availableOnly = false;

  @override
  void initState() {
    super.initState();

    _groupsStream = _groupService.watchGroups();
    _myGroupsStream = _groupService.watchMyGroups();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openCreateGroup() async {
    await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const CreateGroupScreen()),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Open':
        return Colors.green;
      case 'Full':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  List<StudyGroup> _filterGroups(List<StudyGroup> groups) {
    final query = _searchQuery.trim().toLowerCase();

    final filtered = groups.where((group) {
      final matchesSearch =
          group.name.toLowerCase().contains(query) ||
          group.courseCode.toLowerCase().contains(query) ||
          group.description.toLowerCase().contains(query);

      final matchesAvailability =
          !_availableOnly || group.canJoin(_groupService.currentUserId);

      return matchesSearch && matchesAvailability;
    }).toList();

    filtered.sort(
      (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );

    return filtered;
  }

  Widget _buildGroupCard(StudyGroup group) {
    final userId = _groupService.currentUserId;

    final isOwner = group.isOwner(userId);
    final isMember = group.isMember(userId);

    final statusColor = _statusColor(group.status);

    final progress = group.hasValidMembership
        ? (group.memberCount / group.maxMembers).clamp(0.0, 1.0).toDouble()
        : 0.0;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.groups,
                    color: AppTheme.primary,
                    size: 30,
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        group.name,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        group.courseCode,
                        style: const TextStyle(
                          color: AppTheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 8),

                Text(
                  group.status,
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            if (group.description.isNotEmpty)
              Text(
                group.description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),

            const SizedBox(height: 16),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Group membership'),
                Text(
                  '${group.memberCount}/${group.maxMembers}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),

            const SizedBox(height: 8),

            LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              color: statusColor,
              backgroundColor: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(8),
            ),

            const SizedBox(height: 10),

            Text(
              '${group.availableSlots} available slots',
              style: TextStyle(color: statusColor),
            ),

            const SizedBox(height: 12),

            if (isOwner)
              const Chip(
                avatar: Icon(Icons.admin_panel_settings),
                label: Text('Group Owner'),
              )
            else if (isMember)
              const Chip(
                avatar: Icon(Icons.check_circle_outline),
                label: Text('Member'),
              ),

            const SizedBox(height: 8),

            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => GroupDetailsScreen(groupId: group.id),
                    ),
                  );
                },
                icon: const Icon(Icons.info_outline),
                label: const Text('View Group Details'),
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
      appBar: AppBar(title: const Text('Study Groups')),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreateGroup,
        icon: const Icon(Icons.add),
        label: const Text('Create Group'),
      ),

      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  TextField(
                    controller: _searchController,
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value;
                      });
                    },
                    decoration: InputDecoration(
                      hintText: 'Search groups or CSC6222',
                      prefixIcon: const Icon(Icons.search),
                      border: const OutlineInputBorder(),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();

                                setState(() {
                                  _searchQuery = '';
                                });
                              },
                            )
                          : null,
                    ),
                  ),

                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: const Text('All Groups'),
                          selected: !_showMyGroups,
                          onSelected: (_) {
                            setState(() {
                              _showMyGroups = false;
                            });
                          },
                        ),
                      ),

                      const SizedBox(width: 8),

                      Expanded(
                        child: ChoiceChip(
                          label: const Text('My Groups'),
                          selected: _showMyGroups,
                          onSelected: (_) {
                            setState(() {
                              _showMyGroups = true;
                              _availableOnly = false;
                            });
                          },
                        ),
                      ),
                    ],
                  ),

                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Available groups only'),
                    value: _availableOnly,
                    onChanged: _showMyGroups
                        ? null
                        : (value) {
                            setState(() {
                              _availableOnly = value;
                            });
                          },
                  ),
                ],
              ),
            ),

            Expanded(
              child: StreamBuilder<List<StudyGroup>>(
                stream: _showMyGroups ? _myGroupsStream : _groupsStream,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Center(
                      child: Text('Unable to load study groups.'),
                    );
                  }

                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final groups = _filterGroups(snapshot.data ?? []);

                  if (groups.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.groups_outlined,
                              size: 80,
                              color: Colors.grey,
                            ),

                            const SizedBox(height: 16),

                            Text(
                              _showMyGroups
                                  ? 'You have not joined any groups.'
                                  : 'No study groups found.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),

                            const SizedBox(height: 8),

                            const Text(
                              'Create a group or search for classmates.',
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                    itemCount: groups.length,
                    itemBuilder: (context, index) {
                      return _buildGroupCard(groups[index]);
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
