import 'package:flutter/material.dart';

import '../../services/session_service.dart';

class CreateSessionScreen extends StatefulWidget {
  final String groupId;
  final String groupName;

  const CreateSessionScreen({
    super.key,
    required this.groupId,
    required this.groupName,
  });

  @override
  State<CreateSessionScreen> createState() => _CreateSessionScreenState();
}

class _CreateSessionScreenState extends State<CreateSessionScreen> {
  final _formKey = GlobalKey<FormState>();

  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();

  final _sessionService = SessionService();

  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));

  TimeOfDay _selectedTime = const TimeOfDay(hour: 14, minute: 0);

  int _durationMinutes = 60;
  bool _isLoading = false;

  static const Color _primaryColor = Color(0xFF0039A6);

  DateTime get _startTime => DateTime(
    _selectedDate.year,
    _selectedDate.month,
    _selectedDate.day,
    _selectedTime.hour,
    _selectedTime.minute,
  );

  DateTime get _endTime => _startTime.add(Duration(minutes: _durationMinutes));

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    return '${date.month}/${date.day}/${date.year}';
  }

  String _formatTime(DateTime date) {
    return TimeOfDay.fromDateTime(date).format(context);
  }

  Future<void> _selectDate() async {
    final now = DateTime.now();

    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
    );

    if (date != null && mounted) {
      setState(() {
        _selectedDate = date;
      });
    }
  }

  Future<void> _selectTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );

    if (time != null && mounted) {
      setState(() {
        _selectedTime = time;
      });
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _createSession() async {
    if (_isLoading) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (!_startTime.isAfter(DateTime.now())) {
      _showMessage('Please select a future date and time.');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final sessionId = await _sessionService.createSession(
        groupId: widget.groupId,
        title: _titleController.text,
        description: _descriptionController.text,
        location: _locationController.text,
        startTime: _startTime,
        endTime: _endTime,
      );

      if (!mounted) return;

      _showMessage('Study session proposed successfully.');

      Navigator.pop(context, sessionId);
    } catch (error) {
      if (!mounted) return;

      _showMessage(error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  InputDecoration _decoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Schedule Study Session')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'Plan your study session',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                  color: _primaryColor,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.groupName,
                style: const TextStyle(fontSize: 16, color: Colors.black54),
              ),
              const SizedBox(height: 24),

              TextFormField(
                controller: _titleController,
                enabled: !_isLoading,
                maxLength: 100,
                decoration: _decoration('Session title', Icons.title),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter a session title.';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              TextFormField(
                controller: _descriptionController,
                enabled: !_isLoading,
                maxLength: 500,
                maxLines: 4,
                decoration: _decoration(
                  'Description (optional)',
                  Icons.description_outlined,
                ),
              ),

              const SizedBox(height: 16),

              TextFormField(
                controller: _locationController,
                enabled: !_isLoading,
                maxLength: 150,
                decoration: _decoration(
                  'Study location',
                  Icons.location_on_outlined,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter a study location.';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.calendar_today,
                    color: _primaryColor,
                  ),
                  title: const Text('Session date'),
                  subtitle: Text(_formatDate(_selectedDate)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _isLoading ? null : _selectDate,
                ),
              ),

              const SizedBox(height: 8),

              Card(
                child: ListTile(
                  leading: const Icon(Icons.access_time, color: _primaryColor),
                  title: const Text('Start time'),
                  subtitle: Text(_selectedTime.format(context)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _isLoading ? null : _selectTime,
                ),
              ),

              const SizedBox(height: 16),

              DropdownButtonFormField<int>(
                initialValue: _durationMinutes,
                decoration: _decoration(
                  'Session duration',
                  Icons.timer_outlined,
                ),
                items: const [
                  DropdownMenuItem(value: 15, child: Text('15 minutes')),
                  DropdownMenuItem(value: 30, child: Text('30 minutes')),
                  DropdownMenuItem(value: 45, child: Text('45 minutes')),
                  DropdownMenuItem(value: 60, child: Text('1 hour')),
                  DropdownMenuItem(value: 90, child: Text('1 hour 30 minutes')),
                  DropdownMenuItem(value: 120, child: Text('2 hours')),
                  DropdownMenuItem(value: 180, child: Text('3 hours')),
                  DropdownMenuItem(value: 240, child: Text('4 hours')),
                ],
                onChanged: _isLoading
                    ? null
                    : (value) {
                        if (value != null) {
                          setState(() {
                            _durationMinutes = value;
                          });
                        }
                      },
              ),

              const SizedBox(height: 24),

              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Session summary',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Starts: ${_formatDate(_startTime)} '
                      '${_formatTime(_startTime)}',
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Ends: ${_formatDate(_endTime)} '
                      '${_formatTime(_endTime)}',
                    ),
                    const SizedBox(height: 6),
                    Text('Duration: $_durationMinutes minutes'),
                    const SizedBox(height: 12),
                    const Text(
                      'All current group members will '
                      'receive a session invitation.',
                      style: TextStyle(color: Colors.black54),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              ElevatedButton.icon(
                onPressed: _isLoading ? null : _createSession,
                icon: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.event_available),
                label: Text(
                  _isLoading ? 'Creating session...' : 'Propose Study Session',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 17),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
