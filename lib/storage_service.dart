import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<String?> uploadFile(File file, String folder) async {
    try {
      final userId = FirebaseAuth.instance.currentUser!.uid;
      final fileName = file.path.split('/').last;
      final ref = _storage.ref('$folder/$userId/$fileName');

      final uploadTask = ref.putFile(file);

      uploadTask.snapshotEvents.listen((TaskSnapshot snapshot) {
        final progress = snapshot.bytesTransferred / snapshot.totalBytes * 100;
        print('Upload is ${progress.toStringAsFixed(2)} % complete');
      });

      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      // Save URL to Firestore
      await _firestore.collection('uploads').add({
        'userId': userId,
        'fileName': fileName,
        'folder': folder,
        'url': downloadUrl,
        'uploadedAt': FieldValue.serverTimestamp(),
      });

      return downloadUrl;
    } catch (e) {
      print('Upload error: $e');
      return null;
    }
  }

  Future<void> deleteFile(String filePath, String docId) async {
    try {
      final ref = _storage.ref(filePath);
      await ref.delete();

      // Remove Firestore record
      await _firestore.collection('uploads').doc(docId).delete();
    } catch (e) {
      print('Delete error: $e');
    }
  }

  Stream<List<Map<String, dynamic>>> userFilesStream() {
    final userId = FirebaseAuth.instance.currentUser!.uid;
    return _firestore
        .collection('uploads')
        .where('userId', isEqualTo: userId)
        .orderBy('uploadedAt', descending: true)
        .snapshots()
        .map((snapshot) =>
        snapshot.docs.map((doc) => {...doc.data(), 'id': doc.id}).toList());
  }
}
