import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spring_health_member/models/trainer_feedback_model.dart';

void main() {
  group('TrainerFeedbackModel', () {
    test('parses from map correctly (direction defaults to member_to_trainer)', () {
      final now = Timestamp.now();
      final map = {
        'trainerId': 'trn_123',
        'memberId': 'mem_456',
        'memberName': 'Jane Doe',
        'rating': 4.5,
        'comment': 'Great session!',
        'trainerReply': 'Thanks!',
        'createdAt': now,
        'repliedAt': now,
      };

      final model = TrainerFeedbackModel.fromMap(map, 'fb_789');

      expect(model.id, 'fb_789');
      expect(model.trainerId, 'trn_123');
      expect(model.memberId, 'mem_456');
      expect(model.memberName, 'Jane Doe');
      expect(model.rating, 4.5);
      expect(model.comment, 'Great session!');
      expect(model.trainerReply, 'Thanks!');
      expect(model.createdAt, now.toDate());
      expect(model.repliedAt, now.toDate());
      expect(model.direction, 'member_to_trainer');
      expect(model.hasReply, isTrue);
    });

    test('parses trainer-initiated note map correctly', () {
      final now = Timestamp.now();
      final map = {
        'trainerId': 'trn_123',
        'memberId': 'mem_456',
        'memberName': 'Jane Doe',
        'trainerReply': 'Trainer note text',
        'direction': 'trainer_to_member',
        'createdAt': now,
      };

      final model = TrainerFeedbackModel.fromMap(map, 'fb_789');

      expect(model.id, 'fb_789');
      expect(model.trainerId, 'trn_123');
      expect(model.memberId, 'mem_456');
      expect(model.memberName, 'Jane Doe');
      expect(model.rating, 0.0);
      expect(model.comment, isNull);
      expect(model.trainerReply, 'Trainer note text');
      expect(model.createdAt, now.toDate());
      expect(model.repliedAt, isNull);
      expect(model.direction, 'trainer_to_member');
      expect(model.hasReply, isTrue);
    });
  });
}
