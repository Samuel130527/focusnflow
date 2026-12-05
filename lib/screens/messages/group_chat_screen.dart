import 'package:flutter/material.dart';

import '../../models/group_message.dart';
import '../../services/message_service.dart';
import '../../services/group_service.dart';

class GroupChatScreen extends StatefulWidget {
  final String groupId;
  final String groupName;

  const GroupChatScreen({
    super.key,
    required this.groupId,
    required this.groupName,
  });

  @override
  State<GroupChatScreen> createState() => _GroupChatScreenState();
}

class _GroupChatScreenState extends State<GroupChatScreen> {
  final MessageService _messageService = MessageService();
  final GroupService _groupService = GroupService();

  final TextEditingController _messageController = TextEditingController();

  late final Stream<List<GroupMessage>> _messageStream;

  bool _isSending = false;

  @override
  void initState() {
    super.initState();

    _messageStream = _messageService.watchMessages(widget.groupId);
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _sendMessage() async {
    if (_isSending) return;

    final text = _messageController.text.trim();

    if (!GroupMessage.isValidText(text)) {
      _showMessage('Enter a message between 1 and 1000 characters.');
      return;
    }

    setState(() => _isSending = true);

    try {
      await _messageService.sendMessage(groupId: widget.groupId, text: text);

      if (!mounted) return;

      if (_messageController.text.trim() == text) {
        _messageController.clear();
      }
    } catch (_) {
      _showMessage(
        'Unable to send message. Check your connection '
        'and group membership.',
      );
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  Future<void> _deleteMessage(GroupMessage message) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete message?'),
        content: const Text(
          'This message will be replaced with a '
          'deleted-message placeholder.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await _messageService.deleteMessage(
        groupId: widget.groupId,
        messageId: message.id,
      );

      _showMessage('Message deleted.');
    } catch (_) {
      _showMessage('Unable to delete message.');
    }
  }

  String _formatTime(GroupMessage message) {
    if (message.isPending) {
      return 'Sending...';
    }

    final date = message.createdAt!.toLocal();

    final time = TimeOfDay.fromDateTime(date).format(context);

    return '${date.month}/${date.day}/${date.year} $time';
  }

  Widget _buildMessage(GroupMessage message) {
    final userId = _messageService.currentUserId;

    final isMine = message.isSentBy(userId);

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.75,
        ),
        margin: const EdgeInsets.symmetric(vertical: 5, horizontal: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isMine ? const Color(0xFFE3EDFF) : const Color(0xFFF1F1F1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    isMine ? 'You' : message.senderName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0039A6),
                    ),
                  ),
                ),
                if (message.canDelete(userId) && !message.isPending)
                  PopupMenuButton<String>(
                    tooltip: 'Message options',
                    onSelected: (value) {
                      if (value == 'delete') {
                        _deleteMessage(message);
                      }
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete message'),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              message.displayText,
              style: TextStyle(
                color: message.isDeleted ? Colors.grey : Colors.black,
                fontSize: 15,
                fontStyle: message.isDeleted
                    ? FontStyle.italic
                    : FontStyle.normal,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _formatTime(message),
              style: const TextStyle(color: Colors.black54, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessages() {
    return StreamBuilder<List<GroupMessage>>(
      stream: _messageStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Unable to access messages. '
                'Check your connection and membership.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final messages = snapshot.data!;

        if (messages.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.chat_bubble_outline, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text(
                  'No messages yet',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 8),
                Text('Start the conversation!'),
              ],
            ),
          );
        }

        return ListView.builder(
          reverse: true,
          padding: const EdgeInsets.symmetric(vertical: 12),
          itemCount: messages.length,
          itemBuilder: (context, index) {
            final message = messages[messages.length - 1 - index];

            return _buildMessage(message);
          },
        );
      },
    );
  }

  Widget _buildMessageInput() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Colors.black12)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _messageController,
                enabled: !_isSending,
                maxLength: GroupMessage.maxMessageLength,
                minLines: 1,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: 'Type a message...',
                  counterText: '',
                  filled: true,
                  fillColor: const Color(0xFFF5F5F5),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              tooltip: 'Send message',
              onPressed: _isSending ? null : _sendMessage,
              style: IconButton.styleFrom(
                backgroundColor: const Color(0xFF0039A6),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.all(14),
              ),
              icon: _isSending
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.groupName,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 18),
            ),
            const Text('Group Chat', style: TextStyle(fontSize: 12)),
          ],
        ),
      ),
      body: StreamBuilder(
        stream: _groupService.watchGroup(widget.groupId),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Unable to verify membership.'));
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final group = snapshot.data;

          if (group == null ||
              !group.isActive ||
              !group.isMember(_messageService.currentUserId)) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'You no longer have access to this chat.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return Column(
            children: [
              Expanded(child: _buildMessages()),
              _buildMessageInput(),
            ],
          );
        },
      ),
    );
  }
}
