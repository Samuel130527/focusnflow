import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/study_timer.dart';
import '../../services/timer_service.dart';

class StudyTimerScreen extends StatefulWidget {
  final String groupId;
  final String groupName;
  final bool isOwner;

  const StudyTimerScreen({
    super.key,
    required this.groupId,
    required this.groupName,
    required this.isOwner,
  });

  @override
  State<StudyTimerScreen> createState() => _StudyTimerScreenState();
}

class _StudyTimerScreenState extends State<StudyTimerScreen>
    with WidgetsBindingObserver {
  final TimerService _service = TimerService();

  late final Stream<StudyTimer> _timerStream;

  Timer? _ticker;
  Timer? _syncTicker;

  bool _busy = false;
  bool _syncing = false;
  bool _connected = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _timerStream = _service.watchTimer(widget.groupId);

    _synchronize();

    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });

    _syncTicker = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _synchronize(),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _synchronize();
    }
  }

  Future<void> _synchronize() async {
    if (_syncing || _busy) return;

    _syncing = true;

    try {
      await _service.synchronizeClock(widget.groupId);

      if (mounted) {
        setState(() => _connected = true);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _connected = false);
      }
    } finally {
      _syncing = false;
    }
  }

  Future<void> _control(
    String action, {
    int? studyMinutes,
    int? breakMinutes,
  }) async {
    if (_busy) return;

    setState(() => _busy = true);

    try {
      await _service.controlTimer(
        groupId: widget.groupId,
        action: action,
        studyMinutes: studyMinutes,
        breakMinutes: breakMinutes,
      );

      if (mounted) {
        setState(() => _connected = true);
      }
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _configure(StudyTimer timer) async {
    int study = timer.studyMinutes;
    int rest = timer.breakMinutes;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, update) {
            return AlertDialog(
              title: const Text('Timer Settings'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Study: $study minutes'),
                  Slider(
                    value: study.toDouble(),
                    min: 1,
                    max: 120,
                    divisions: 119,
                    label: '$study',
                    onChanged: (value) {
                      update(() => study = value.round());
                    },
                  ),
                  Text('Break: $rest minutes'),
                  Slider(
                    value: rest.toDouble(),
                    min: 1,
                    max: 30,
                    divisions: 29,
                    label: '$rest',
                    onChanged: (value) {
                      update(() => rest = value.round());
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed == true && mounted) {
      await _control('configure', studyMinutes: study, breakMinutes: rest);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    _syncTicker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Study Timer'),
        actions: [
          IconButton(
            onPressed: _synchronize,
            icon: const Icon(Icons.sync),
            tooltip: 'Synchronize timer',
          ),
        ],
      ),
      body: StreamBuilder<StudyTimer>(
        stream: _timerStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Text(
        'Timer error: ${snapshot.error}',
        textAlign: TextAlign.center,
      ),
    ),
  );
}

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final timer = snapshot.data!;
          final now = _service.serverNow;

          final completed =
              timer.isCompletedAt(now) || timer.status == 'completed';

          final running = timer.isRunning && !completed;

          final status = completed
              ? 'Completed'
              : running
              ? 'Running'
              : timer.isPaused
              ? 'Paused'
              : 'Ready';

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Text(
                    widget.groupName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _connected
                        ? 'Clock synchronized'
                        : 'Clock not synchronized — retrying',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _connected ? Colors.green : Colors.orange,
                    ),
                  ),
                  const SizedBox(height: 32),
                  Center(
                    child: SizedBox(
                      width: 230,
                      height: 230,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox.expand(
                            child: CircularProgressIndicator(
                              value: timer.progressAt(now),
                              strokeWidth: 10,
                              backgroundColor: Colors.grey.shade200,
                              color: timer.isStudyPhase
                                  ? Colors.blue
                                  : Colors.green,
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                timer.isStudyPhase
                                    ? 'FOCUS SESSION'
                                    : 'BREAK TIME',
                              ),
                              const SizedBox(height: 8),
                              Text(
                                timer.formattedTime(now),
                                style: const TextStyle(
                                  fontSize: 46,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(status),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  if (widget.isOwner) ...[
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        FilledButton.icon(
                          onPressed: _busy || !_connected || running
                              ? null
                              : () => _control(
                                  timer.isPaused ? 'resume' : 'start',
                                ),
                          icon: const Icon(Icons.play_arrow),
                          label: Text(timer.isPaused ? 'Resume' : 'Start'),
                        ),
                        OutlinedButton.icon(
                          onPressed: _busy || !_connected || !running
                              ? null
                              : () => _control('pause'),
                          icon: const Icon(Icons.pause),
                          label: const Text('Pause'),
                        ),
                        OutlinedButton.icon(
                          onPressed: _busy || !_connected
                              ? null
                              : () => _control('reset'),
                          icon: const Icon(Icons.refresh),
                          label: const Text('Reset'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton(
                      onPressed: _busy || !_connected || running
                          ? null
                          : () => _control('switchPhase'),
                      child: Text(
                        timer.isStudyPhase
                            ? 'Switch to Break'
                            : 'Switch to Study',
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _busy || !_connected || running
                          ? null
                          : () => _configure(timer),
                      icon: const Icon(Icons.settings),
                      label: const Text('Timer Settings'),
                    ),
                  ] else
                    const Center(
                      child: Text(
                        'The group owner controls this timer.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  const SizedBox(height: 20),
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.school),
                          title: const Text('Study duration'),
                          trailing: Text('${timer.studyMinutes} min'),
                        ),
                        ListTile(
                          leading: const Icon(Icons.coffee),
                          title: const Text('Break duration'),
                          trailing: Text('${timer.breakMinutes} min'),
                        ),
                        const ListTile(
                          leading: Icon(Icons.groups),
                          title: Text('Shared group timer'),
                          subtitle: Text('Synchronized across group members'),
                        ),
                      ],
                    ),
                  ),
                  if (_busy) const LinearProgressIndicator(),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
