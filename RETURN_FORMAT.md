A. Files changed
- `firestore.rules`
- `spring_health_member_app/lib/models/notification_model.dart`
- `spring_health_member_app/lib/screens/notifications/widgets/notification_tile.dart`
- `spring_health_member_app/lib/services/social_service.dart`
- `spring_health_member_app/lib/services/in_app_notification_service.dart`
- `spring_health_member_app/test/services/social_service_test.dart`

B. In-app notification behavior shipped
- Like/comment actions trigger writes to `notifications/{recipientAuthUid}/items/{id}` via `InAppNotificationService`.
- Notifications parse using `NotificationType.social` (new enum value) and display on the "All" tab with `Icons.people_rounded` and `AppColors.neonOrange`.
- The notification body uses the name of the actor and avoids generic titles if the actor's name is known, looking up from the members collection.
- Actions guard against deduplication loops using a 60-second in-memory tracker per post & user, and they prevent self-notification.

C. Push notification decision: deferred or reused existing backend sender
- DEFERRED: A dedicated push handling architecture or Cloud Function specifically for social feeds should be added securely in T17-3 or a future follow-up task. No fake behavior is shipped.

D. Rules changes
- Adjusted the `firestore.rules` block for `/notifications/{uid}/items/{itemId}` to include `allow create: if isSignedIn();` so that any signed-in member can write a notification to another member's subcollection securely without having full write access. Read/update/delete operations remain scoped to the document owner or an admin.

E. Tests added/updated
- Added `spring_health_member_app/test/services/social_service_test.dart` to verify that `AppNotification` serializes and deserializes the `NotificationType.social` property cleanly through the `fromMap` parsing logic required by architecture rules.

F. Final verification results
- `flutter analyze --no-pub` reported 0 issues.
- `flutter test --no-pub` executed the new unit test without failure.

G. Explicit deferred item note if push was not implemented securely
- Sending FCM pushes directly from the mobile client is insecure/impossible with the current HTTP v1 FCM API and the lack of an existing generic personal notification cloud function that the app uses for this scope. This feature is deferred until a scalable `onCreate` Cloud Function is introduced in T17-3.
