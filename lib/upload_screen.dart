import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'storage_service.dart';

class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  final StorageService _storageService = StorageService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Upload Files")),
      body: Column(
        children: [
          ElevatedButton.icon(
            icon: const Icon(Icons.upload_file),
            label: const Text("Pick and Upload File"),
            onPressed: _pickAndUpload,
          ),
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: _storageService.userFilesStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final files = snapshot.data ?? [];
                if (files.isEmpty) {
                  return const Center(child: Text("No files uploaded"));
                }
                return ListView.builder(
                  itemCount: files.length,
                  itemBuilder: (context, index) {
                    final file = files[index];
                    return ListTile(
                      leading: file['url'].toString().endsWith('.png') ||
                          file['url'].toString().endsWith('.jpg') ||
                          file['url'].toString().endsWith('.jpeg')
                          ? Image.network(file['url'], width: 50, height: 50)
                          : const Icon(Icons.insert_drive_file),
                      title: Text(file['fileName']),
                      subtitle: Text(file['folder']),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete),
                        onPressed: () => _storageService
                            .deleteFile(
                            '${file['folder']}/${file['userId']}/${file['fileName']}',
                            file['id']),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickAndUpload() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: false,
    );

    if (result != null && result.files.single.path != null) {
      final file = File(result.files.single.path!);
      final folder = 'uploads'; // can customize per type or user

      final url = await _storageService.uploadFile(file, folder);
      if (url != null) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("File uploaded successfully")));
      } else {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text("Upload failed")));
      }
    }
  }
}
