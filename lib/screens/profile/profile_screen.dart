import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../app/app_theme.dart';
import '../../models/student_profile.dart';
import '../../services/profile_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _profileService = ProfileService();
  final _user = FirebaseAuth.instance.currentUser;

  final _nameController = TextEditingController();
  final _degreeController = TextEditingController();
  final _coursesController = TextEditingController();
  final _availabilityController = TextEditingController();

  String _academicLevel = 'Graduate';
  String _contactPreference = 'In-app messaging';

  bool _isLoading = true;
  bool _isSaving = false;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _loadFailed = false;
    });

    try {
      final profile = await _profileService.getProfile();

      if (!mounted) return;

      _nameController.text = profile?.fullName ?? _user?.displayName ?? '';

      _degreeController.text = profile?.degreeProgram ?? '';

      _coursesController.text = profile?.courses.join(', ') ?? '';

      _availabilityController.text = profile?.availability ?? '';

      _academicLevel = profile?.academicLevel ?? 'Graduate';

      _contactPreference = profile?.contactPreference ?? 'In-app messaging';
    } catch (e) {
      if (!mounted) return;

      setState(() => _loadFailed = true);

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Unable to load profile.')));
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    final user = _user;
    if (user == null) return;

    setState(() => _isSaving = true);

    try {
      final courses = _coursesController.text
          .split(',')
          .map((course) => course.trim())
          .where((course) => course.isNotEmpty)
          .toSet()
          .toList();

      final profile = StudentProfile(
        uid: user.uid,
        fullName: _nameController.text.trim(),
        email: user.email ?? '',
        degreeProgram: _degreeController.text.trim(),
        academicLevel: _academicLevel,
        courses: courses,
        availability: _availabilityController.text.trim(),
        contactPreference: _contactPreference,
      );

      await _profileService.saveProfile(profile);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile saved successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to save profile. Try again.'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _degreeController.dispose();
    _coursesController.dispose();
    _availabilityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Profile')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _loadFailed
          ? Center(
              child: TextButton(
                onPressed: _loadProfile,
                child: const Text('Retry loading profile'),
              ),
            )
          : SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 500),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const CircleAvatar(
                            radius: 45,
                            backgroundColor: AppTheme.primary,
                            child: Icon(
                              Icons.person,
                              color: Colors.white,
                              size: 50,
                            ),
                          ),
                          const SizedBox(height: 16),

                          Text(
                            _user?.displayName ?? 'Student',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 6),

                          const Text(
                            'Georgia State University',
                            textAlign: TextAlign.center,
                          ),

                          const SizedBox(height: 32),

                          TextFormField(
                            controller: _nameController,
                            decoration: const InputDecoration(
                              labelText: 'Full Name',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Enter your name';
                              }
                              return null;
                            },
                          ),

                          const SizedBox(height: 16),

                          TextFormField(
                            initialValue: _user?.email,
                            readOnly: true,
                            decoration: const InputDecoration(
                              labelText: 'Email Address',
                              prefixIcon: Icon(Icons.email_outlined),
                            ),
                          ),

                          const SizedBox(height: 16),

                          TextFormField(
                            controller: _degreeController,
                            decoration: const InputDecoration(
                              labelText: 'Degree Program',
                              prefixIcon: Icon(Icons.school_outlined),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Enter your degree';
                              }
                              return null;
                            },
                          ),

                          const SizedBox(height: 16),

                          DropdownButtonFormField<String>(
                            initialValue: _academicLevel,
                            decoration: const InputDecoration(
                              labelText: 'Academic Level',
                            ),
                            items: ['Undergraduate', 'Graduate', 'Doctoral']
                                .map((level) {
                                  return DropdownMenuItem(
                                    value: level,
                                    child: Text(level),
                                  );
                                })
                                .toList(),
                            onChanged: (value) {
                              if (value != null) {
                                setState(() {
                                  _academicLevel = value;
                                });
                              }
                            },
                          ),

                          const SizedBox(height: 16),

                          TextFormField(
                            controller: _coursesController,
                            maxLines: 2,
                            decoration: const InputDecoration(
                              labelText: 'Enrolled Courses',
                              hintText: 'Separate courses with commas',
                              prefixIcon: Icon(Icons.menu_book),
                            ),
                          ),

                          const SizedBox(height: 16),

                          TextFormField(
                            controller: _availabilityController,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              labelText: 'Study Availability',
                              hintText: 'Monday 2 PM - 5 PM',
                              prefixIcon: Icon(Icons.calendar_month),
                            ),
                          ),

                          const SizedBox(height: 16),

                          DropdownButtonFormField<String>(
                            initialValue: _contactPreference,
                            decoration: const InputDecoration(
                              labelText: 'Contact Preference',
                            ),
                            items: ['In-app messaging', 'Email'].map((
                              preference,
                            ) {
                              return DropdownMenuItem(
                                value: preference,
                                child: Text(preference),
                              );
                            }).toList(),
                            onChanged: (value) {
                              if (value != null) {
                                setState(() {
                                  _contactPreference = value;
                                });
                              }
                            },
                          ),

                          const SizedBox(height: 28),

                          ElevatedButton.icon(
                            onPressed: _isSaving ? null : _saveProfile,
                            icon: _isSaving
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.save),
                            label: Text(
                              _isSaving ? 'Saving...' : 'Save Profile',
                            ),
                          ),

                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
