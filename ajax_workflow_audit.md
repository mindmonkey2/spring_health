# AjAX Workflow Audit Report

## A. AjAX Implementation Status Summary
The AjAX workflow is **partially implemented and currently disjointed**. While the basic skeleton for Trainer Studio entry, session progression, and finalization is wired, the AI functionality in `TrainerAjaxService` is simulated with deterministic logic rather than actual AI calls. There is a critical disconnect between the Studio and Member apps: Studio writes session data to `sessions`, but some Member App screens attempt to read from `trainingSessions`. Additionally, there is a major architectural violation regarding `memberAuthUid` vs `memberId` usage during session generation. Test coverage for the core AjAX logic is non-existent.

## B. End-to-End Flow Walkthrough
1. **Trainer Entry:** In the Studio app, a trainer scans a member and is taken to the `TrainerScanScreen`. A new session is initialized.
2. **Readiness & Warmup:** Depending on session history, the trainer navigates to `FlexibilityAssessmentScreen` or `TrainerReadinessScreen`, then to `TrainerWarmupScreen`.
3. **AI Generation (Simulated):** During warmup, `TrainerAjaxService.analyzeAndGenerate()` is called. It fetches member history but uses hardcoded logic (deterministic array cycling based on time) to build a workout plan, writing to the `sessions` collection.
4. **Active Session:** The trainer views and guides the session via `TrainerSessionScreen`, marking sets as complete.
5. **Cooldown & Finalization:** The flow moves to `TrainerStretchingScreen`. The session is finalized via `TrainerAjaxService.finalizeSession()`, which aggregates data into `workouts`, updates `personalbests`, writes to `gamification_events`, `wearableSnapshots`, and sends a notification.
6. **Member Consumption:**
    - The member sees the live session via `FitnessDashboardScreen` -> `LiveSessionScreen` (reads `sessions`).
    - There is also `MemberSessionScreen` which reads from `trainingSessions` (a disjointed collection).
    - Post-session, `PostSessionSummaryScreen` displays the result.
    - `AiCoachScreen` handles asynchronous diet/workout plan generation via actual Gemini models in `AiCoachService`.

## C. File-by-File Evidence List
*   **Entry/Flow:**
    *   `spring_health_studio/lib/screens/trainer/trainer_scan_screen.dart` (Routing entry)
    *   `spring_health_studio/lib/screens/trainer/trainer_readiness_screen.dart` -> `TrainerWarmupScreen`
    *   `spring_health_studio/lib/screens/trainer/trainer_warmup_screen.dart` (Triggers `TrainerAjaxService`)
    *   `spring_health_studio/lib/screens/trainer/trainer_session_screen.dart`
    *   `spring_health_studio/lib/screens/trainer/trainer_stretching_screen.dart` (Triggers `finalizeSession`)
*   **Services:**
    *   `spring_health_studio/lib/services/trainer_ajax_service.dart` (Simulated AI)
    *   `spring_health_member_app/lib/services/ai_coach_service.dart` (Real Gemini implementation)
*   **Member App Consumers:**
    *   `spring_health_member_app/lib/screens/fitness/live_session_screen.dart` (Reads `sessions`)
    *   `spring_health_member_app/lib/screens/workout/member_session_screen.dart` (Reads `trainingSessions` - Disconnected)
    *   `spring_health_member_app/lib/screens/ai_coach/ai_coach_screen.dart`

## D. Firestore Collections Read/Write Map
*   **`sessions`**:
    *   *Studio Write:* `TrainerAjaxService.analyzeAndGenerate` (merges exercises), `finalizeSession` (updates status). `SessionService` (creates/updates).
    *   *Member Read:* `LiveSessionScreen`.
*   **`trainingSessions`**:
    *   *Member Read:* `MemberSessionScreen`. (Disconnect: Studio writes to `sessions`).
*   **`workouts`**:
    *   *Studio Write:* `finalizeSession` (creates historical record).
*   **`personalbests`**:
    *   *Studio Read/Write:* `TrainerAjaxService` reads for weights, `finalizeSession` updates records.
*   **`healthProfiles`**:
    *   *Studio Read:* `TrainerAjaxService` (checks medical hold).
*   **`aiPlans`**:
    *   *Studio Read:* `TrainerAjaxService` (current focus).
*   **`wearableSnapshots`**:
    *   *Studio Read/Write:* `TrainerAjaxService` (reads daily doc, writes post-session stats).
*   **`gamification_events`**:
    *   *Studio Write:* `finalizeSession` (awards XP).
*   **`notifications`**:
    *   *Studio Write:* `finalizeSession` (sends completion notification).

## E. Test Coverage Found
*   **None.** Running `find . -type f -name "*test*" -o -name "*_test.dart" | grep -i "ajax"` yielded zero results. There are no tests covering `TrainerAjaxService` or `AiCoachService`.

## F. Missing Tests / Weak Spots
*   **Missing Service Tests:** `TrainerAjaxService` and `AiCoachService` have 0% coverage.
*   **Missing Flow Tests:** No integration tests exist for the Trainer app sequence (`Scan` -> `Readiness` -> `Warmup` -> `Session` -> `Stretching`).
*   **Missing Consumer Tests:** No tests for `LiveSessionScreen` or `MemberSessionScreen` adapting to real-time Firestore updates.
*   **Weak Spot (Fake AI):** `TrainerAjaxService` does not connect to an LLM. It hardcodes exercise selection and uses `DateTime.now().microsecond` for randomness.

## G. Architecture or Rule Violations
1.  **`memberId` vs `auth.uid` Violation (CRITICAL):**
    *   In `TrainerWarmupScreen.dart` (line 71), `TrainerAjaxService.analyzeAndGenerate` is called with:
        `memberId: widget.member.id,`
        `memberAuthUid: widget.member.id,` (This is completely wrong. `member.id` is passed as `memberAuthUid`).
    *   As a result, `TrainerAjaxService` attempts to read `aiPlans` and `wearableSnapshots` using `member.id`, which violates the rule that those collections are keyed by `auth.uid`.
2.  **Disconnected Screens (Unreachable/Dead code):**
    *   `MemberSessionScreen` in Member App queries `trainingSessions`. However, `TrainerAjaxService` and `SessionService` in Studio manage state in the `sessions` collection. This screen is functionally dead unless populated manually.
3.  **Fake Gemini Implementation in Studio:**
    *   The prompt asked to check the Gemini model string in `TrainerAjaxService`. **There is no model string.** The service fakes AI generation. (Conversely, `AiCoachService` in Member app uses `gemini-2.5-flash-preview-04-17`).

## H. Mermaid Flow Diagram

```mermaid
graph TD
    %% Studio Flow
    subgraph Studio App (Trainer)
        A[TrainerScanScreen] -->|New Session Created| B{First Session?}
        B -- Yes --> C[FlexibilityAssessmentScreen]
        B -- No --> D[TrainerReadinessScreen]
        C --> E[TrainerWarmupScreen]
        D --> E

        E -->|Trainer starts warmup| F[[TrainerAjaxService.analyzeAndGenerate]]
        F -.->|Simulated AI writes exercises| DB_Sessions[(Firestore: sessions)]
        F -.->|Reads history| DB_PB[(Firestore: personalbests, workouts)]

        E -->|Warmup Complete| G[TrainerSessionScreen]
        G -->|Active Workout| H[TrainerStretchingScreen]
        H -->|End Session| I[[TrainerAjaxService.finalizeSession]]
    end

    %% Database Writes on Finalization
    subgraph Firestore Data
        I -->|Update status| DB_Sessions
        I -->|Log record| DB_Workouts[(Firestore: workouts)]
        I -->|Update PRs| DB_PB
        I -->|Award XP| DB_Gamification[(Firestore: gamification_events)]
        I -->|Daily Stats| DB_Wearable[(Firestore: wearableSnapshots)]
        I -->|Notify Member| DB_Notifications[(Firestore: notifications)]
    end

    %% Member App Flow
    subgraph Member App (Consumer)
        M1[FitnessDashboardScreen] -->|Listens to| DB_Sessions
        M1 -->|Session Active| M2[LiveSessionScreen]
        M2 -->|Session Complete| M3[PostSessionSummaryScreen]

        M4[AiCoachScreen] -->|Requests Diet/Workout| M5[[AiCoachService]]
        M5 -.->|Real AI Generation| Gemini((Gemini API))

        M6[MemberSessionScreen] -.->|DISCONNECTED| DB_Train[(Firestore: trainingSessions)]
    end
```

## I. Final Verdict
**Partially Ready / Needs Fixes**
The architectural wiring and UI screens exist, but the core engine (`TrainerAjaxService`) is a deterministic stub, not an AI service. Furthermore, a critical `memberAuthUid` mapping violation in `TrainerWarmupScreen` breaks data retrieval for AI planning, and `MemberSessionScreen` is querying the wrong collection. The lack of tests poses a huge risk for production rollout.
