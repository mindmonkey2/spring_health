# AjAX Enterprise Architecture & Implementation Suggestions

Based on an audit of the Spring Health ecosystem (both Studio and Member App), the current AjAX implementation represents a proof-of-concept. To make AjAX a robust, scalable, and enterprise-ready AI coaching system, the following broad improvements are highly recommended.

## 1. Unified Collection & State Management (Critical)
**Issue:** The system currently suffers from a split-brain problem. The Studio app writes live sessions to `sessions`, while the Member App reads from `sessions` (in `LiveSessionScreen`) but also attempts to read from a disconnected `trainingSessions` collection (in `MemberSessionScreen`).
**Suggestion:**
*   **Deprecate `trainingSessions`:** Standardize purely on the `sessions` collection for all live session state.
*   **Remove Dead Code:** Delete `MemberSessionScreen` or merge its specific UI features into `LiveSessionScreen` to maintain a single source of truth for the member's view of an active session.

## 2. Proper Identity & Key Usage (Security & Integrity)
**Issue:** `TrainerWarmupScreen` passes `widget.member.id` to `TrainerAjaxService.analyzeAndGenerate` for both the `memberId` and `memberAuthUid` parameters. This violates the core architectural rule separating the member's Firestore document ID (`memberId`) and their Firebase Authentication UID (`memberAuthUid`), causing AI planning to query incorrect documents.
**Suggestion:**
*   **Fix Parameter Passing:** Ensure `memberAuthUid` is properly resolved (e.g., via `member.uid` or a lookup) before calling AjAX generation.
*   **Strict Typing:** Implement domain-driven design wrapper types (e.g., `MemberId` vs `AuthUid`) to prevent accidental passing of one string type into the argument of another.

## 3. Real AI Integration & Prompt Engineering
**Issue:** `TrainerAjaxService` fakes AI generation using deterministic, time-based array cycling (e.g., `nowTime.microsecond % length`). Conversely, `AiCoachService` uses the real Gemini API but constructs prompts manually in the client.
**Suggestion:**
*   **Backend AI Execution:** Move the Gemini API calls out of the client devices. Client devices should write a "session generation request" document to Firestore. A Cloud Function or dedicated backend service should pick this up, call the LLM, and write the generated exercises back to the session document. This protects API keys, centralizes prompt logic, and allows for much better retry mechanisms.
*   **Structured Outputs:** Use Gemini's structured output capabilities (or function calling/tools) strictly, and validate the JSON schema using a backend library (like Zod if using Node.js functions) before writing to the database, preventing app crashes caused by bad LLM output formatting.

## 4. Robust Error Handling & Retry Logic
**Issue:** In `AiCoachService`, failures simply throw generic exceptions (`Exception('AjAX returned an invalid plan. Please try again.')`), causing poor UX.
**Suggestion:**
*   **Implement Retry with Backoff:** Network calls or LLM formatting errors should automatically retry (e.g., up to 3 times) before surfacing an error to the user.
*   **Fallback Plans:** If the AI fails entirely, the system should gracefully fallback to a standard template based on the user's goal rather than showing a generic error state.

## 5. Comprehensive Testing Suite
**Issue:** There are zero tests covering either `TrainerAjaxService` or `AiCoachService`.
**Suggestion:**
*   **Unit Tests:** Create unit tests with mock Firestore and Mock AI services to test the prompt construction, context building (RPE, health profile, wearable stats), and JSON parsing logic.
*   **Integration Tests:** Write tests simulating the flow: Session Creation -> Warmup -> AI Generation -> Session Active -> Finalization.
*   **Pact / Contract Tests:** Define a strict JSON schema for what AjAX outputs and ensure both apps have tests that validate their UI can handle edge cases (e.g., missing fields, empty arrays, null values).

## 6. Real-time Concurrency Control
**Issue:** Multiple writes to personal bests and workouts occur sequentially or in a batch but without checking for concurrent modifications.
**Suggestion:**
*   **Transactions:** Operations like updating `personalbests` or awarding gamification XP in `finalizeSession` should be wrapped in Firestore Transactions to handle concurrent updates safely, especially if a user logs a workout simultaneously via the Member App while the Trainer finalizes a session.

## 7. Context Optimization & Cost Management
**Issue:** `AiCoachService` pulls full documents (Health Profile, PRs, Wearables) and injects them entirely into the prompt context.
**Suggestion:**
*   **Context Windowing:** Filter and pass only strictly relevant data to the LLM to reduce token usage and improve response speed. For example, pass only PRs for the targeted muscle groups of the day, rather than the entire PR history.
