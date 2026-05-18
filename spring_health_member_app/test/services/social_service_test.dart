import 'package:flutter_test/flutter_test.dart';
import 'package:spring_health_member/models/notification_model.dart';

void main() {
  group('Social Notifications Tests', () {
    test('AppNotification correctly parses social notification type', () {
      final json = {
        'type': 'social',
        'title': 'Test Title',
        'body': 'Test Body',
      };

      final notification = AppNotification.fromFirestore(json, 'notif1');

      expect(notification.type, NotificationType.social);
      expect(notification.title, 'Test Title');
      expect(notification.body, 'Test Body');
    });

    test('AppNotification correctly serializes social notification type', () {
      final notification = AppNotification(
        id: 'notif2',
        type: NotificationType.social,
        title: 'Title',
        body: 'Body',
        isRead: false,
        createdAt: DateTime.now(),
      );

      final json = notification.toFirestore();

      expect(json['type'], 'social');
    });
  });
}
