import 'package:flutter/material.dart';

import '../../services/push_notification_service.dart';

class PushNotificationButton extends StatefulWidget {
  const PushNotificationButton({super.key});

  @override
  State<PushNotificationButton> createState() => _PushNotificationButtonState();
}

class _PushNotificationButtonState extends State<PushNotificationButton> {
  final _service = PushNotificationService.instance;

  bool _busy = false;

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _enable() async {
    if (_busy) return;

    setState(() => _busy = true);

    try {
      final enabled = await _service.enableAnnouncements();

      _showMessage(
        enabled
            ? 'Announcement notifications enabled.'
            : 'Notification permission was not granted.',
      );
    } catch (_) {
      _showMessage('Unable to enable push notifications.');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _disable() async {
    if (_busy) return;

    setState(() => _busy = true);

    try {
      await _service.disableAnnouncements();

      _showMessage('Announcement notifications disabled.');
    } catch (_) {
      _showMessage('Unable to disable notifications.');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_service.isSupported) {
      return const SizedBox.shrink();
    }

    return PopupMenuButton<String>(
      enabled: !_busy,
      tooltip: 'Push notification settings',
      icon: _busy
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.notifications_active_outlined),
      onSelected: (value) async {
        if (value == 'enable') {
          await _enable();
        } else if (value == 'disable') {
          await _disable();
        }
      },
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'enable', child: Text('Enable announcements')),
        PopupMenuItem(value: 'disable', child: Text('Disable announcements')),
      ],
    );
  }
}
