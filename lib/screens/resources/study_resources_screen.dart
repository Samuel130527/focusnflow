import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';

import '../../models/study_resource.dart';
import '../../services/storage_service.dart';

class StudyResourcesScreen extends StatefulWidget {
  final String groupId;
  final String groupName;

  const StudyResourcesScreen({
    super.key,
    required this.groupId,
    required this.groupName,
  });

  @override
  State<StudyResourcesScreen> createState() => _StudyResourcesScreenState();
}

class _StudyResourcesScreenState extends State<StudyResourcesScreen> {
  final _service = StorageService();

  late final Stream<List<StudyResource>> _resources;

  bool _busy = false;
  bool _uploading = false;
  double _progress = 0;

  @override
  void initState() {
    super.initState();

    _resources = _service.watchResources(widget.groupId);
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _upload() async {
    if (_busy) return;

    setState(() => _busy = true);

    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'webp'],
      );

      if (result.isEmpty || !mounted) return;

      final file = result.single;

      final size = await file.length();

      if (size == null) {
        _showMessage('Unable to determine file size.');
        return;
      }

      if (!StudyResource.isValidFile(file.name, size)) {
        _showMessage('Unsupported file or file exceeds 10 MB.');
        return;
      }

      final bytes = await file.readAsBytes();

      if (!mounted) return;

      if (!StudyResource.isValidFile(file.name, bytes.length)) {
        _showMessage('Invalid file content or size.');
        return;
      }

      setState(() {
        _uploading = true;
        _progress = 0;
      });

      await _service.uploadResource(
        groupId: widget.groupId,
        name: file.name,
        bytes: bytes,
        onProgress: (value) {
          if (mounted) {
            setState(() => _progress = value);
          }
        },
      );

      _showMessage('Resource uploaded successfully.');
    } catch (e) {
      debugPrint('RESOURCE UPLOAD ERROR: $e');
      _showMessage('Upload failed. Check access and connection.');
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _uploading = false;
        });
      }
    }
  }

  Future<void> _download(StudyResource resource) async {
    if (_busy) return;

    setState(() => _busy = true);

    try {
      final bytes = await _service.downloadResource(widget.groupId, resource);

      if (!mounted) return;

      if (resource.isImage) {
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(resource.name),
            content: InteractiveViewer(child: Image.memory(bytes)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          ),
        );
      } else {
        final path = await FilePicker.saveFile(
          dialogTitle: 'Save study resource',
          fileName: resource.name,
          bytes: bytes,
        );

        if (path != null) {
          _showMessage('Resource saved.');
        }
      }
    } catch (_) {
      _showMessage('Unable to open or save this resource.');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _delete(StudyResource resource) async {
    if (_busy) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete resource?'),
        content: Text('Remove ${resource.name} from this group?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);

    try {
      await _service.deleteResource(widget.groupId, resource);

      _showMessage('Resource deleted.');
    } catch (_) {
      _showMessage('Unable to delete resource.');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Study Resources')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _busy ? null : _upload,
        icon: const Icon(Icons.upload_file),
        label: const Text('Upload'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.groupName,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text('Share PDFs and images with group members.'),
                  const SizedBox(height: 4),
                  const Text('Maximum file size: 10 MB'),
                ],
              ),
            ),
            if (_uploading) ...[
              LinearProgressIndicator(value: _progress),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text('Uploading: ${(_progress * 100).round()}%'),
              ),
            ] else if (_busy)
              const LinearProgressIndicator(),
            Expanded(
              child: StreamBuilder<List<StudyResource>>(
                stream: _resources,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    debugPrint('RESOURCE STREAM ERROR: ${snapshot.error}');
                    return const Center(
                      child: Text('Unable to load resources.'),
                    );
                  }

                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final resources = snapshot.data!;

                  if (resources.isEmpty) {
                    return const Center(child: Text('No study resources yet.'));
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                    itemCount: resources.length,
                    itemBuilder: (context, index) {
                      final resource = resources[index];

                      final isUploader =
                          resource.uploaderId == _service.currentUserId;

                      return Card(
                        child: ListTile(
                          leading: Icon(
                            resource.isPdf
                                ? Icons.picture_as_pdf
                                : Icons.image_outlined,
                            size: 32,
                          ),
                          title: Text(resource.name),
                          subtitle: Text(
                            '${resource.formattedSize} | '
                            '${isUploader ? "Uploaded by you" : "Group member"}',
                          ),
                          onTap: _busy ? null : () => _download(resource),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Open resource',
                                icon: const Icon(Icons.download),
                                onPressed: _busy
                                    ? null
                                    : () => _download(resource),
                              ),
                              if (isUploader)
                                IconButton(
                                  tooltip: 'Delete resource',
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.red,
                                  ),
                                  onPressed: _busy
                                      ? null
                                      : () => _delete(resource),
                                ),
                            ],
                          ),
                        ),
                      );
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
