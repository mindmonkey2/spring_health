// lib/services/trainer_feedback_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/trainer_feedback_model.dart';

class TrainerFeedbackService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _feedbackRef =>
      _db.collection('trainerFeedback');

  /// Stream all feedback for a trainer
  Stream<List<TrainerFeedbackModel>> streamFeedback(String trainerId) {
    return _feedbackRef
        .where('trainerId', isEqualTo: trainerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => TrainerFeedbackModel.fromMap(d.data(), d.id))
              .toList(),
        );
  }

  /// Fetch all feedback once (Member App side)
  Future<List<TrainerFeedbackModel>> getFeedback(String trainerId) async {
    final snap = await _feedbackRef
        .where('trainerId', isEqualTo: trainerId)
        .orderBy('createdAt', descending: true)
        .get();
    return snap.docs
        .map((d) => TrainerFeedbackModel.fromMap(d.data(), d.id))
        .toList();
  }

  /// Get feedback specific to a member (trainer-initiated notes)
  Stream<List<TrainerFeedbackModel>> getFeedbackForMember(String memberId) {
    return _feedbackRef
        .where('memberId', isEqualTo: memberId)
        .where('direction', isEqualTo: 'trainer_to_member')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => TrainerFeedbackModel.fromMap(d.data(), d.id))
              .toList(),
        );
  }

  /// Submit new feedback from a member
  Future<void> submitFeedback({
    required String trainerId,
    required String memberId,
    required String memberName,
    required String memberPhone,
    required String workoutType,
    required String message,
    required int rating,
  }) async {
    final now = DateTime.now();
    final feedback = TrainerFeedbackModel(
      id: '',
      trainerId: trainerId,
      memberId: memberId,
      memberName: memberName,
      rating: rating.toDouble(),
      comment: '[$workoutType] $message', // Map workoutType and message to comment
      direction: 'member_to_trainer',
      createdAt: now,
    );
    await _feedbackRef.add(feedback.toMap());
  }
}
