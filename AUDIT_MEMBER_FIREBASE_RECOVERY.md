# Audit Report: member-firebase-recovery

## 1. Root-Cause Findings and Exact Files Involved

### Issue 1: Spring Social "coming soon" still appears on main screen
*   **Root Cause:** The Spring Social card onTap function pushes a hardcoded `SocialComingSoonScreen` instead of navigating to the real social implementation.
*   **Exact File:** `spring_health_member_app/lib/screens/home/home_screen.dart`
*   **Mismatch Details:** The user is sent to a placeholder screen, yet `SocialFeedScreen` and `MemberWallScreen` are fully implemented and available in the project. The UI simply needs to connect the card tap to either push the route or switch to the main navigation "Social" tab (index 2).

### Issue 2: Train tab flow unclear
*   **Root Cause:** The bottom navigation tab is named "Train", mapping to `FitnessDashboardScreen`.
*   **Exact File:** `spring_health_member_app/lib/screens/main_screen.dart`
*   **Mismatch Details:** In `ECOSYSTEM_AUDIT_AND_USER_FLOW.md`, this is described as the "Fitness dashboard". The naming "Train" creates ambiguity. Renaming the tab label to "Fitness" aligns with the screen name and expected context.

### Issue 3: Social feed errors and post FAB not working
*   **Root Cause:** The `FloatingActionButton` pushes to a named route (`/social/create`) that is not registered in the app's routing table. Additionally, the `post_detail_screen.dart` incorrectly passes `widget.currentMemberId` as the `memberAuthUid` when creating comments, violating `firestore.rules` which strictly enforce `ownsRequestByMemberAuthUid()` for comments.
*   **Exact Files:**
    *   `spring_health_member_app/lib/screens/social/social_feed_screen.dart`
    *   `spring_health_member_app/lib/screens/social/member_wall_screen.dart`
    *   `spring_health_member_app/lib/screens/social/post_detail_screen.dart`
    *   `spring_health_member_app/lib/main.dart`
*   **Mismatch Details:**
    *   `main.dart` is missing a `routes:` map for `/social/create` to resolve to `CreatePostScreen`.
    *   `member_wall_screen.dart` sends an empty string `''` for `memberAuthUid`.
    *   `post_detail_screen.dart` (line 113) sends `currentMemberId` as `memberAuthUid` to `SocialService.instance.addComment`. It must fetch the actual authenticated UID (e.g. `FirebaseAuthService.instance.currentUser?.uid`).
    *   `firestore.rules` (line 522): `allow create: if ownsRequestByMemberAuthUid();` dictates that comment creation *must* have the correct Auth UID.

### Issue 4: AjAX stale / plan generation issues
*   **Root Cause:** The AI plan generation calls (`getCachedWorkoutPlan`, `getCachedDietPlan`, `generateWorkoutPlan`, etc.) pass the firestore document `memberId` instead of the required `memberAuthUid`.
*   **Exact Files:**
    *   `spring_health_member_app/lib/screens/ai_coach/ai_coach_screen.dart`
    *   `firestore.rules`
*   **Mismatch Details:**
    *   In `ai_coach_screen.dart` (e.g. lines 96, 112, 160), the service calls use `widget.memberId`. They must use `FirebaseAuthService.instance.currentUser?.uid`.
    *   In `firestore.rules`, there is an exact duplicate and conflicting block. Line 403 has `match /aiPlans/{memberId}` while line 441 has `match /aiPlans/{memberAuthUid}`. The `memberId` block must be removed since memory explicitly states: "NEVER use memberId to query aiPlans... these must use the Firebase Auth UID (memberAuthUid)".

### Issue 5: Profile picture upload failure
*   **Root Cause:** The image upload is incorrectly using `_memberId` to save the photo under the storage path `member_photos/${_memberId}/profile.jpg`.
*   **Exact File:** `spring_health_member_app/lib/screens/profile/profile_screen.dart` (and potentially `edit_profile_screen.dart`)
*   **Mismatch Details:** `storage.rules` enforces that the file path UID exactly matches `request.auth.uid`. The code must use `FirebaseAuthService.instance.currentUser!.uid` to respect the security rules for Firebase Storage.

### Issue 6: Goal setup permission-denied
*   **Root Cause:** The `GoalSetSheet` requires an `authUid` parameter. `MemberGoalScreen` is currently retrieving the `memberId` via `FirebaseAuthService.instance.getCurrentMemberId()` and passing that into the `authUid` field.
*   **Exact File:** `spring_health_member_app/lib/screens/profile/member_goal_screen.dart`
*   **Mismatch Details:** When `GoalSetSheet` attempts to write to `/memberGoals/{authUid}`, the `firestore.rules` enforce `isOwnDocument(memberAuthUid)` which checks `request.auth.uid`. Writing with the Firestore `memberId` causes the permission denied error. It must use the real Auth UID.

### Issue 7: Personal bests screen error
*   **Root Cause:** Two issues: 1) The service is targeting the wrong collection name (`personal_bests` vs `personalbests`). 2) There is a mismatch in how personalbests are keyed vs queried.
*   **Exact Files:**
    *   `spring_health_member_app/lib/services/personal_best_service.dart`
    *   `spring_health_member_app/lib/screens/fitness/personal_bests_screen.dart`
    *   `spring_health_member_app/lib/screens/fitness/post_session_summary_screen.dart`
    *   `firestore.rules`
*   **Mismatch Details:**
    *   `PersonalBestService` uses `_db.collection('personal_bests').doc(uid)` but the collection in `firestore.rules` (line 269) and other services is `personalbests` (no underscore).
    *   `post_session_summary_screen.dart` queries `collection('personalbests').doc(widget.memberAuthUid)`. However, `firestore.rules` specifies `match /personalbests/{docId}` with `ownsResourceByMemberId()` and `(isSignedIn() && resource.data.memberId == request.auth.uid)`. Meaning the docId is meant to be the `memberId`, not `memberAuthUid`. The memory also confirms that `personalbests` use `memberId`. So `post_session_summary_screen.dart` is fetching with the wrong ID, and `PersonalBestService` is accessing the wrong collection string.

### Issue 8: Fitness test should likely move to Studio trainer flow
*   **Root Cause:** The "Fitness Tests" tab still exists in the Member app's `HealthProfileScreen` where it can be viewed and incorrectly modified.
*   **Exact File:** `spring_health_member_app/lib/screens/health/health_profile_screen.dart`
*   **Mismatch Details:** The tab and associated UI need to be removed from the member app, as tests are administered strictly by trainers in the Studio app.

---

## 2. Recommended Fix Order

1.  **Firebase Storage Rules & Permissions (High Priority / Blocking Fixes):**
    *   Fix **Profile picture upload failure** (Issue 5): Update the Firebase Storage path to use `authUid` instead of `memberId`.
    *   Fix **Goal setup permission-denied** (Issue 6): Update `MemberGoalScreen` to pass `authUid` to `GoalSetSheet`.
2.  **Firestore Query Key Mismatches (High Priority Data Fixes):**
    *   Fix **AjAX stale / plan generation issues** (Issue 4): Resolve `firestore.rules` duplication and pass `authUid` to AiCoach services.
    *   Fix **Personal bests screen error** (Issue 7): Rename collection reference to `personalbests` and update `post_session_summary_screen.dart` to query by `memberId`.
3.  **Routing & UI State Issues (Medium Priority User Flow Fixes):**
    *   Fix **Social feed errors and post FAB not working** (Issue 3): Register `/social/create` route in `main.dart` and pass correct `authUid` in `post_detail_screen.dart`.
    *   Fix **Spring Social "coming soon"** (Issue 1): Route the Home Screen card to `MemberWallScreen` or index 2 (Social tab).
4.  **UI Consistency / Feature Migration (Low Priority / Cleanup):**
    *   Fix **Train tab flow unclear** (Issue 2): Rename main screen tab from "Train" to "Fitness".
    *   Fix **Fitness test should likely move to Studio trainer flow** (Issue 8): Remove the "Fitness Tests" tab from the Member App `HealthProfileScreen`.

---

## 3. Code / Rules / Schema Inconsistencies Summary

*   **`firestore.rules` Duplication:** Lines 403 and 441 both define rules for `aiPlans`, but one uses `{memberId}` and the other uses `{memberAuthUid}`. Based on memory, `memberAuthUid` is correct and `{memberId}` must be removed.
*   **Storage Path vs Rules Mismatch:** Profile photo upload targets `member_photos/{memberId}/profile.jpg`, but `storage.rules` explicitly enforces `match /member_photos/{uid}.jpg`.
*   **Collection Naming Typo:** `PersonalBestService` queries `personal_bests` while `firestore.rules` and `post_session_summary_screen.dart` query `personalbests`.
*   **Social `memberAuthUid` vs `memberId` Misuse:** The `CommentModel` schema and `posts/{postId}/comments` rules require an `ownsRequestByMemberAuthUid()` check, but the member app currently forces `widget.currentMemberId` into the `memberAuthUid` field when adding comments.
*   **Personal Bests Query Key Mismatch:** The `personalbests` rules and established memory dictates `memberId` ownership, but `post_session_summary_screen.dart` attempts to fetch the doc using `memberAuthUid`.
