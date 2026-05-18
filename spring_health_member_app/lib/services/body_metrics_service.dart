import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import '../models/body_metrics_model.dart';
import 'firebase_auth_service.dart';

class BodyMetricsService {
  final FirebaseFirestore _db;
  final FirebaseStorage _storage;
  static const _col = 'bodyMetrics';

  BodyMetricsService({
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  })  : _db = firestore ?? FirebaseFirestore.instance,
        _storage = storage ?? FirebaseStorage.instance;

  // Add a new entry
  Future<void> addMetrics(BodyMetricsModel metrics, {File? imageFile}) async {
    try {
      final docRef = _db.collection(_col).doc();
      String? uploadedPhotoUrl;

      if (imageFile != null) {
        final authUid = FirebaseAuthService.instance.currentUser?.uid;
        if (authUid != null) {
          final storageRef = _storage
              .ref()
              .child('body_metrics_photos/$authUid/${docRef.id}.jpg');
          final uploadTask = await storageRef.putFile(
            imageFile,
            SettableMetadata(contentType: 'image/jpeg'),
          );
          uploadedPhotoUrl = await uploadTask.ref.getDownloadURL();
        } else {
          debugPrint('BodyMetricsService: No auth uid for photo upload');
        }
      }

      final finalMetrics = BodyMetricsModel(
        id: docRef.id,
        memberId: metrics.memberId,
        weight: metrics.weight,
        height: metrics.height,
        bodyFat: metrics.bodyFat,
        chest: metrics.chest,
        waist: metrics.waist,
        hips: metrics.hips,
        arms: metrics.arms,
        thighs: metrics.thighs,
        notes: metrics.notes,
        photoUrl: uploadedPhotoUrl ?? metrics.photoUrl,
        recordedAt: metrics.recordedAt,
      );

      await docRef.set(finalMetrics.toMap());
      debugPrint('BodyMetricsService: Entry saved successfully');
    } catch (e) {
      debugPrint('BodyMetricsService: Error saving — $e');
      rethrow;
    }
  }

  // Real-time stream — newest first, last 30 entries
  Stream<List<BodyMetricsModel>> getMetricsStream(String memberId) {
    return _db
        .collection(_col)
        .where('memberId', isEqualTo: memberId)
        .orderBy('recordedAt', descending: true)
        .limit(30)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => BodyMetricsModel.fromMap(d.data(), d.id))
              .toList(),
        );
  }

  // Delete a single entry
  Future<void> deleteMetrics(String id) async {
    try {
      await _db.collection(_col).doc(id).delete();
    } catch (e) {
      debugPrint('BodyMetricsService: Error deleting — $e');
      rethrow;
    }
  }
}
