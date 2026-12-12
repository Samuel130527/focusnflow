import 'package:flutter/material.dart';

import '../../models/study_task.dart';
import '../../models/study_plan.dart';
import '../../services/study_planner_service.dart';
import '../../services/planner_storage_service.dart';
import '../../services/availability_service.dart';
import '../../services/my_schedule_service.dart';
import '../../services/resource_recommendation_service.dart';
import '../../models/planner_preferences.dart';

import 'dart:async';

import '../../services/analytics_service.dart';

class StudyPlannerScreen extends StatefulWidget {
  const StudyPlannerScreen({super.key});

  @override
  State<StudyPlannerScreen> createState() => _StudyPlannerScreenState();
}

class _StudyPlannerScreenState extends State<StudyPlannerScreen> {
  final _storage = PlannerStorageService();

  late final Stream<List<StudyTask>> _tasksStream;

  PlannerComparison? _comparison;

  TimeOfDay _availableFrom = const TimeOfDay(hour: 14, minute: 0);

  TimeOfDay _availableUntil = const TimeOfDay(hour: 18, minute: 0);

  int _planningDays = 7;
  int _preferredStudyMinutes = 50;

  String _learningPreference = 'Mixed';
  bool _busy = false;
  bool _loadingPreferences = true;

  @override
  void initState() {
    super.initState();

    _tasksStream = _storage.watchTasks();

    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    try {
      final preferences = await _storage.loadPreferences();

      if (!mounted) return;

      setState(() {
        _preferredStudyMinutes = preferences.preferredStudyMinutes;

        _learningPreference = preferences.learningPreference;

        _planningDays = preferences.planningDays;

        _availableFrom = TimeOfDay(
          hour: preferences.availableFromMinutes ~/ 60,
          minute: preferences.availableFromMinutes % 60,
        );

        _availableUntil = TimeOfDay(
          hour: preferences.availableUntilMinutes ~/ 60,
          minute: preferences.availableUntilMinutes % 60,
        );

        _comparison = null;
      });
    } catch (error) {
      _showMessage(
        'Unable to load saved preferences. '
        'Using default settings.',
      );
    } finally {
      if (mounted) {
        setState(() => _loadingPreferences = false);
      }
    }
  }

  Future<void> _savePreferences() async {
    if (_busy || _loadingPreferences) return;

    final preferences = PlannerPreferences(
      preferredStudyMinutes: _preferredStudyMinutes,
      learningPreference: _learningPreference,
      availableFromMinutes: _availableFrom.hour * 60 + _availableFrom.minute,
      availableUntilMinutes: _availableUntil.hour * 60 + _availableUntil.minute,
      planningDays: _planningDays,
    );

    if (!preferences.isValid) {
      _showMessage('Please check your availability settings.');
      return;
    }

    setState(() => _busy = true);

    try {
      await _storage.savePreferences(preferences);

      _showMessage('Study preferences saved.');
    } catch (error) {
      _showMessage('Unable to save preferences. Please try again.');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  String _dateTime(DateTime value) {
    final date = MaterialLocalizations.of(context).formatShortDate(value);

    final time = TimeOfDay.fromDateTime(value).format(context);

    return '$date $time';
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _addTask(List<StudyTask> existingTasks) async {
    final title = TextEditingController();
    final course = TextEditingController();
    final effort = TextEditingController(text: '60');
    final resource = TextEditingController();

    final formKey = GlobalKey<FormState>();

    int difficulty = 2;

    DateTime deadline = DateTime.now().add(const Duration(days: 3));

    final prerequisites = <String>{};

    try {
      final task = await showDialog<StudyTask>(
        context: context,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, update) {
              return AlertDialog(
                title: const Text('Add Study Task'),
                content: SizedBox(
                  width: 500,
                  child: SingleChildScrollView(
                    child: Form(
                      key: formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextFormField(
                            controller: title,
                            maxLength: 150,
                            decoration: const InputDecoration(
                              labelText: 'Task name',
                            ),
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                ? 'Enter a task name'
                                : null,
                          ),
                          TextFormField(
                            controller: course,
                            maxLength: 20,
                            decoration: const InputDecoration(
                              labelText: 'Course code',
                              hintText: 'CSC6222',
                            ),
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                ? 'Enter a course code'
                                : null,
                          ),
                          TextFormField(
                            controller: effort,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Estimated study minutes',
                            ),
                            validator: (value) {
                              final minutes = int.tryParse(value ?? '');

                              if (minutes == null ||
                                  minutes < 1 ||
                                  minutes > 1440) {
                                return 'Enter 1–1440 minutes';
                              }

                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          DropdownButtonFormField<int>(
                            initialValue: difficulty,
                            decoration: const InputDecoration(
                              labelText: 'Difficulty',
                            ),
                            items: const [
                              DropdownMenuItem(value: 1, child: Text('Low')),
                              DropdownMenuItem(value: 2, child: Text('Medium')),
                              DropdownMenuItem(value: 3, child: Text('High')),
                            ],
                            onChanged: (value) {
                              update(() {
                                difficulty = value ?? 2;
                              });
                            },
                          ),
                          const SizedBox(height: 12),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.calendar_today),
                            title: const Text('Deadline'),
                            subtitle: Text(_dateTime(deadline)),
                            onTap: () async {
                              final date = await showDatePicker(
                                context: context,
                                initialDate: deadline,
                                firstDate: DateTime.now(),
                                lastDate: DateTime.now().add(
                                  const Duration(days: 365),
                                ),
                              );

                              if (date == null || !context.mounted) {
                                return;
                              }

                              final time = await showTimePicker(
                                context: context,
                                initialTime: TimeOfDay.fromDateTime(deadline),
                              );

                              if (time == null || !context.mounted) {
                                return;
                              }

                              update(() {
                                deadline = DateTime(
                                  date.year,
                                  date.month,
                                  date.day,
                                  time.hour,
                                  time.minute,
                                );
                              });
                            },
                          ),
                          TextFormField(
                            controller: resource,
                            maxLength: 1000,
                            decoration: const InputDecoration(
                              labelText: 'Study resource (optional)',
                              hintText: 'Lecture notes or syllabus',
                            ),
                          ),
                          if (existingTasks.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            const Text(
                              'Prerequisite tasks',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            ...existingTasks.map(
                              (task) => CheckboxListTile(
                                title: Text(task.title),
                                subtitle: Text(task.courseCode),
                                value: prerequisites.contains(task.id),
                                onChanged: (checked) {
                                  update(() {
                                    if (checked == true) {
                                      if (prerequisites.length < 20) {
                                        prerequisites.add(task.id);
                                      }
                                    } else {
                                      prerequisites.remove(task.id);
                                    }
                                  });
                                },
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: () {
                      if (!formKey.currentState!.validate()) {
                        return;
                      }

                      if (!deadline.isAfter(DateTime.now())) {
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          const SnackBar(
                            content: Text('Choose a future deadline.'),
                          ),
                        );
                        return;
                      }

                      Navigator.pop(
                        dialogContext,
                        StudyTask(
                          id: _storage.createTaskId(),
                          title: title.text.trim(),
                          courseCode: course.text.trim().toUpperCase(),
                          deadline: deadline,
                          estimatedMinutes: int.parse(effort.text),
                          difficulty: difficulty,
                          prerequisiteIds: prerequisites.toList(),
                          resource: resource.text.trim(),
                        ),
                      );
                    },
                    child: const Text('Save Task'),
                  ),
                ],
              );
            },
          );
        },
      );

      if (task == null || !mounted) return;

      setState(() => _busy = true);

      await _storage.saveTask(task);

      if (mounted) {
        setState(() => _comparison = null);
        _showMessage('Study task saved.');
      }
    } catch (error) {
      _showMessage(error.toString());
    } finally {
      title.dispose();
      course.dispose();
      effort.dispose();
      resource.dispose();

      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _deleteTask(StudyTask task) async {
    try {
      await _storage.deleteTask(task.id);

      if (mounted) {
        setState(() => _comparison = null);
      }

      _showMessage('Task removed.');
    } catch (error) {
      _showMessage(error.toString());
    }
  }

  Future<void> _selectAvailability(bool start) async {
    final selected = await showTimePicker(
      context: context,
      initialTime: start ? _availableFrom : _availableUntil,
    );

    if (selected == null || !mounted) return;

    setState(() {
      if (start) {
        _availableFrom = selected;
      } else {
        _availableUntil = selected;
      }

      _comparison = null;
    });
  }

  Future<void> _generate(List<StudyTask> tasks) async {
    if (_busy || _loadingPreferences) return;

    if (tasks.isEmpty) {
      _showMessage('Add at least one study task.');
      return;
    }

    final startMinutes = _availableFrom.hour * 60 + _availableFrom.minute;

    final endMinutes = _availableUntil.hour * 60 + _availableUntil.minute;

    if (endMinutes <= startMinutes) {
      _showMessage('Availability end must be after start.');
      return;
    }

    final now = DateTime.now();

    final windows = List.generate(_planningDays, (index) {
      final day = DateTime(now.year, now.month, now.day + index);

      return AvailabilityWindow(
        start: DateTime(
          day.year,
          day.month,
          day.day,
          _availableFrom.hour,
          _availableFrom.minute,
        ),
        end: DateTime(
          day.year,
          day.month,
          day.day,
          _availableUntil.hour,
          _availableUntil.minute,
        ),
      );
    });

    setState(() {
      _busy = true;
      _comparison = null;
    });

    try {
      final busyPeriods = await MyScheduleService().fetchBusyPeriods(
        from: now,
        until: windows.last.end,
      );

      if (!mounted) return;

      final freeWindows = AvailabilityService.excludeBusyPeriods(
        availability: windows,
        busyPeriods: busyPeriods,
      );

      final comparison = StudyPlannerService(
        maxBlockMinutes: _preferredStudyMinutes,
      ).compare(tasks: tasks, availability: freeWindows, now: DateTime.now());

      setState(() {
        _comparison = comparison;
      });

      unawaited(
        AnalyticsService.instance.logPlanGenerated(
          taskCount: tasks.length,
          scheduledCount: comparison.optimized.completedTasks,
        ),
      );

      _showMessage(
        'Plan generated using your current '
        'accepted group sessions.',
      );
    } catch (error) {
      _showMessage(
        'Unable to verify your group schedule. '
        'Please check your connection and try again.',
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Widget _heading(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 12),
      child: Text(
        title,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _metric(String label, String baseline, String optimized) {
    return Row(
      children: [
        Expanded(flex: 2, child: Text(label)),
        Expanded(child: Text(baseline, textAlign: TextAlign.center)),
        Expanded(child: Text(optimized, textAlign: TextAlign.center)),
      ],
    );
  }

  Widget _results(PlannerComparison comparison) {
    final baseline = comparison.baseline;
    final plan = comparison.optimized;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading('Algorithm Comparison'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _metric('Metric', 'Baseline', 'Optimized'),
                const Divider(),
                _metric(
                  'Scheduled tasks',
                  '${baseline.completedTasks}',
                  '${plan.completedTasks}',
                ),
                const Divider(),
                _metric(
                  'Deadline risks',
                  '${baseline.deadlineRisks}',
                  '${plan.deadlineRisks}',
                ),
                const Divider(),
                _metric(
                  'Peak daily workload',
                  '${baseline.peakDailyWorkload} min',
                  '${plan.peakDailyWorkload} min',
                ),
                const Divider(),
                _metric(
                  'Workload imbalance',
                  baseline.workloadImbalance.toStringAsFixed(1),
                  plan.workloadImbalance.toStringAsFixed(1),
                ),
                const Divider(),
                _metric(
                  'Overlapping blocks',
                  baseline.hasOverlaps ? 'Yes' : 'No',
                  plan.hasOverlaps ? 'Yes' : 'No',
                ),
              ],
            ),
          ),
        ),
        _heading('Recommended Study Plan'),
        Text(
          '${plan.completedTasks} of '
          '${plan.totalTasks} tasks scheduled',
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(value: plan.completionRate),
        const SizedBox(height: 12),
        Text('Study time: ${plan.totalStudyMinutes} minutes'),
        Text('Recovery time: ${plan.totalBreakMinutes} minutes'),
        const SizedBox(height: 12),
        ...plan.blocks.map(
          (block) => Card(
            child: ListTile(
              leading: Icon(
                block.isBreak ? Icons.coffee : Icons.school,
                color: block.isBreak ? Colors.green : Colors.blue,
              ),
              title: Text(block.title),
              subtitle: Text(
                '${block.courseCode}\n'
                '${_dateTime(block.start)} – '
                '${TimeOfDay.fromDateTime(block.end).format(context)}',
              ),
              trailing: Text('${block.durationMinutes} min'),
              isThreeLine: true,
            ),
          ),
        ),
        if (plan.unscheduled.isNotEmpty) ...[
          _heading('Unscheduled Tasks'),
          ...plan.unscheduled.map(
            (item) => Card(
              child: ListTile(
                leading: const Icon(Icons.warning_amber, color: Colors.orange),
                title: Text(item.task.title),
                subtitle: Text(item.reason),
              ),
            ),
          ),
        ],
        _heading('Planning Explanation'),
        Text(
          'The planner compares deadline-first, '
          'minimum-slack-first and shortest-task-first '
          'scheduling. It selects a candidate based on '
          'task completion and workload balance. '
          'Study blocks are limited to $_preferredStudyMinutes minutes, '
          'with recovery breaks based on difficulty.',
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AI Study Planner')),
      body: StreamBuilder<List<StudyTask>>(
        stream: _tasksStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Unable to load tasks: ${snapshot.error}'),
            );
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final tasks = snapshot.data!;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 850),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const Text(
                    'Plan your academic workload',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Create a personalized study schedule '
                    'using deadlines, difficulty, '
                    'prerequisites and availability.',
                  ),
                  _heading('My Study Tasks'),
                  FilledButton.icon(
                    onPressed: _busy || _loadingPreferences
                        ? null
                        : () => _addTask(tasks),
                    icon: const Icon(Icons.add),
                    label: const Text('Add Study Task'),
                  ),
                  if (tasks.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(20),
                      child: Text(
                        'No study tasks yet.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ...tasks.map(
                    (task) => Card(
                      child: ListTile(
                        title: Text(task.title),
                        subtitle: Text(
                          '${task.courseCode} • '
                          '${task.estimatedMinutes} min • '
                          '${task.difficultyLabel}\n'
                          'Due: ${_dateTime(task.deadline)}'
                          '${task.resource.isEmpty ? '' : '\nResource: ${task.resource}'}',
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: _busy || _loadingPreferences
                              ? null
                              : () => _deleteTask(task),
                        ),
                      ),
                    ),
                  ),
                  _heading('Personalized Study Preferences'),

                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Preferred study block duration',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),

                          const SizedBox(height: 8),

                          Text('$_preferredStudyMinutes minutes'),

                          Slider(
                            value: _preferredStudyMinutes.toDouble(),
                            min: 15,
                            max: 90,
                            divisions: 15,
                            label: '$_preferredStudyMinutes min',
                            onChanged: _busy || _loadingPreferences
                                ? null
                                : (value) {
                                    setState(() {
                                      _preferredStudyMinutes = value.round();

                                      _comparison = null;
                                    });
                                  },
                          ),

                          const Divider(),

                          const Text(
                            'Preferred learning activities',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),

                          const SizedBox(height: 12),

                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: ['Mixed', 'Visual', 'Reading', 'Practice']
                                .map((preference) {
                                  return ChoiceChip(
                                    label: Text(preference),
                                    selected: _learningPreference == preference,
                                    onSelected: _busy || _loadingPreferences
                                        ? null
                                        : (_) {
                                            setState(() {
                                              _learningPreference = preference;
                                            });
                                          },
                                  );
                                })
                                .toList(),
                          ),

                          const SizedBox(height: 12),

                          const Text(
                            'Recovery breaks are estimated '
                            'using task difficulty.',
                          ),
                        ],
                      ),
                    ),
                  ),

                  _heading('Recommended Study Resources'),

                  if (tasks.isEmpty)
                    const Text('Add study tasks to receive recommendations.'),

                  ...tasks.map(
                    (task) => Card(
                      child: ExpansionTile(
                        leading: const Icon(Icons.lightbulb_outline),
                        title: Text(task.title),
                        subtitle: Text(task.courseCode),
                        children:
                            ResourceRecommendationService.recommend(
                                  task: task,
                                  preference: _learningPreference,
                                )
                                .map(
                                  (recommendation) => ListTile(
                                    leading: const Icon(
                                      Icons.check_circle_outline,
                                    ),
                                    title: Text(recommendation),
                                  ),
                                )
                                .toList(),
                      ),
                    ),
                  ),
                  _heading('Daily Availability'),
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          title: const Text('Available from'),
                          trailing: Text(_availableFrom.format(context)),
                          onTap: _busy || _loadingPreferences
                              ? null
                              : () => _selectAvailability(true),
                        ),
                        ListTile(
                          title: const Text('Available until'),
                          trailing: Text(_availableUntil.format(context)),
                          onTap: _busy || _loadingPreferences
                              ? null
                              : () => _selectAvailability(false),
                        ),
                        ListTile(
                          title: const Text('Planning days'),
                          trailing: Text('$_planningDays'),
                        ),
                        Slider(
                          value: _planningDays.toDouble(),
                          min: 1,
                          max: 14,
                          divisions: 13,
                          label: '$_planningDays days',
                          onChanged: _busy || _loadingPreferences
                              ? null
                              : (value) {
                                  setState(() {
                                    _planningDays = value.round();
                                    _comparison = null;
                                  });
                                },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: _busy || _loadingPreferences
                        ? null
                        : _savePreferences,
                    icon: const Icon(Icons.save_outlined),
                    label: const Text('Save Study Preferences'),
                  ),

                  const SizedBox(height: 12),

                  FilledButton.icon(
                    onPressed: _busy || _loadingPreferences
                        ? null
                        : () => _generate(tasks),
                    icon: const Icon(Icons.auto_awesome),
                    label: const Text('Generate Study Plan'),
                  ),
                  if (_busy) const LinearProgressIndicator(),
                  if (_comparison != null) _results(_comparison!),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
