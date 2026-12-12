import 'package:flutter/material.dart';

import '../../app/app_theme.dart';
import '../../models/study_group.dart';
import '../../services/group_service.dart';
import '../messages/group_chat_screen.dart';
import '../sessions/study_sessions_screen.dart';
import '../timer/study_timer_screen.dart';
import '../resources/study_resources_screen.dart';
import '../../services/remote_config_service.dart';

class GroupDetailsScreen extends StatefulWidget {
  final String groupId;

  const GroupDetailsScreen({super.key, required this.groupId});

  @override
  State<GroupDetailsScreen> createState() => _GroupDetailsScreenState();
}

class _GroupDetailsScreenState extends State<GroupDetailsScreen> {
  final GroupService _groupService = GroupService();

  late final Stream<StudyGroup?> _groupStream;

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();

    _groupStream = _groupService.watchGroup(widget.groupId);
  }

  Future<void> _performAction(
    Future<void> Function() action,
    String successMessage,
  ) async {
    if (_isLoading) return;

    setState(() => _isLoading = true);

    try {
      await action();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(successMessage), backgroundColor: Colors.green),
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
        setState(() => _isLoading = false);
      }
    }
  }

  Future<bool> _confirmAction(String title, String message) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Confirm'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _joinGroup() async {
    await _performAction(
      () => _groupService.joinGroup(widget.groupId),
      'You joined the study group!',
    );
  }

  Future<void> _leaveGroup() async {
    final confirmed = await _confirmAction(
      'Leave Group',
      'Are you sure you want to leave this group?',
    );

    if (!confirmed || !mounted) return;

    await _performAction(
      () => _groupService.leaveGroup(widget.groupId),
      'You left the study group.',
    );
  }

  Future<void> _removeMember(String memberId) async {
    final confirmed = await _confirmAction(
      'Remove Member',
      'Are you sure you want to remove this member?',
    );

    if (!confirmed || !mounted) return;

    await _performAction(
      () => _groupService.removeMember(widget.groupId, memberId),
      'Member removed successfully.',
    );
  }

  Future<void> _closeGroup() async {
    final confirmed = await _confirmAction(
      'Close Study Group',
      'This will deactivate the group for all members. '
          'Do you want to continue?',
    );

    if (!confirmed || !mounted) return;

    await _performAction(
      () => _groupService.closeGroup(widget.groupId),
      'Study group closed successfully.',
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

  Widget _buildMemberList(StudyGroup group, String userId) {
    return Card(
      child: Column(
        children: group.memberIds.asMap().entries.map((entry) {
          final memberId = entry.value;
          final isOwner = group.isOwner(memberId);
          final isCurrentUser = memberId == userId;

          final label = isCurrentUser
              ? 'You'
              : isOwner
              ? 'Group Owner'
              : 'Member ${entry.key + 1}';

          return ListTile(
            leading: CircleAvatar(
              child: Icon(isOwner ? Icons.admin_panel_settings : Icons.person),
            ),
            title: Text(label),
            subtitle: Text(isOwner ? 'Owner' : 'Student member'),
            trailing: group.isOwner(userId) && !isOwner && group.isActive
                ? IconButton(
                    tooltip: 'Remove member',
                    icon: const Icon(Icons.person_remove, color: Colors.red),
                    onPressed: _isLoading
                        ? null
                        : () => _removeMember(memberId),
                  )
                : null,
          );
        }).toList(),
      ),
    );
  }

  Widget _buildDetails(StudyGroup group) {
    final userId = _groupService.currentUserId;

    final isOwner = group.isOwner(userId);
    final isMember = group.isMember(userId);

    final statusColor = _statusColor(group.status);

    final progress = group.hasValidMembership
        ? (group.memberCount / group.maxMembers).clamp(0.0, 1.0).toDouble()
        : 0.0;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Icon(Icons.groups, size: 80, color: AppTheme.primary),

        const SizedBox(height: 16),

        Text(
          group.name,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 8),

        Text(
          group.courseCode,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 18,
            color: AppTheme.primary,
            fontWeight: FontWeight.w600,
          ),
        ),

        const SizedBox(height: 12),

        Center(
          child: Chip(
            label: Text(group.status, style: TextStyle(color: statusColor)),
          ),
        ),

        const SizedBox(height: 20),

        const Text(
          'About this group',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 8),

        Text(
          group.description.isEmpty
              ? 'No description provided.'
              : group.description,
        ),

        const SizedBox(height: 24),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const Text(
                  'Group Membership',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 16),

                Text(
                  '${group.memberCount} / '
                  '${group.maxMembers}',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: statusColor,
                  ),
                ),

                const SizedBox(height: 12),

                LinearProgressIndicator(
                  value: progress,
                  minHeight: 10,
                  color: statusColor,
                  borderRadius: BorderRadius.circular(8),
                ),

                const SizedBox(height: 12),

                Text('${group.availableSlots} available slots'),
              ],
            ),
          ),
        ),

        const SizedBox(height: 24),

        if (group.isActive && group.hasValidMembership && isMember) ...[
          ElevatedButton.icon(
            onPressed: _isLoading
                ? null
                : () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => GroupChatScreen(
                          groupId: group.id,
                          groupName: group.name,
                        ),
                      ),
                    );
                  },
            icon: const Icon(Icons.chat_bubble_outline),
            label: const Text('Open Group Chat'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),

          const SizedBox(height: 24),
        ],

        if (group.isActive && group.hasValidMembership && isMember) ...[
          ElevatedButton.icon(
            onPressed: _isLoading
                ? null
                : () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => StudySessionsScreen(
                          groupId: group.id,
                          groupName: group.name,
                        ),
                      ),
                    );
                  },
            icon: const Icon(Icons.calendar_month),
            label: const Text('Study Sessions'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
          const SizedBox(height: 24),
        ],
        if (group.isActive && group.hasValidMembership && isMember) ...[
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => StudyTimerScreen(
                    groupId: group.id,
                    groupName: group.name,
                    isOwner: isOwner,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.timer),
            label: const Text('Open Study Timer'),
          ),
        ],

        if (isMember) ...[
          const Text(
            'Group Members',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 12),

          _buildMemberList(group, userId),

          const SizedBox(height: 24),
        ],
        if (group.isActive &&
            group.hasValidMembership &&
            isMember &&
            RemoteConfigService.instance.resourcesEnabled) ...[
          const SizedBox(height: 16),

          FilledButton.icon(
            onPressed: _isLoading
                ? null
                : () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => StudyResourcesScreen(
                          groupId: group.id,
                          groupName: group.name,
                        ),
                      ),
                    );
                  },
            icon: const Icon(Icons.folder_outlined),
            label: const Text('Study Resources'),
          ),

          const SizedBox(height: 24),
        ],

        if (!group.isActive)
          const Center(child: Text('This study group is closed.'))
        else if (!group.hasValidMembership)
          const Center(child: Text('Membership data is unavailable.'))
        else if (isOwner) ...[
          const Center(
            child: Chip(
              avatar: Icon(Icons.admin_panel_settings),
              label: Text('You are the group owner'),
            ),
          ),

          const SizedBox(height: 16),

          OutlinedButton.icon(
            onPressed: _isLoading ? null : _closeGroup,
            icon: const Icon(Icons.cancel_outlined, color: Colors.red),
            label: const Text(
              'Close Study Group',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ] else if (isMember)
          OutlinedButton.icon(
            onPressed: _isLoading ? null : _leaveGroup,
            icon: const Icon(Icons.exit_to_app),
            label: const Text('Leave Group'),
          )
        else
          ElevatedButton.icon(
            onPressed: _isLoading || !group.canJoin(userId) ? null : _joinGroup,
            icon: const Icon(Icons.group_add),
            label: Text(group.isFull ? 'Group is Full' : 'Join Study Group'),
          ),

        if (_isLoading) ...[
          const SizedBox(height: 16),
          const Center(child: CircularProgressIndicator()),
        ],

        const SizedBox(height: 24),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Group Details')),
      body: SafeArea(
        child: StreamBuilder<StudyGroup?>(
          stream: _groupStream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(child: Text('Unable to load group details.'));
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final group = snapshot.data;

            if (group == null) {
              return const Center(child: Text('Study group not found.'));
            }

            return _buildDetails(group);
          },
        ),
      ),
    );
  }
}
