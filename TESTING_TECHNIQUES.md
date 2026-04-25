# Testing Techniques Used — MuteMate

## Overview

MuteMate was tested using three techniques: unit testing, functional testing, and integration testing. These were applied across all modules — authentication, gamification, shop, avatar customization, games, lectures, face recognition, SignBuddy AI chatbot, and the Speech to Sign module — to ensure correctness, reliability, and system-wide consistency.

---

## 1. Unit Testing

Unit testing verifies individual service functions in isolation using mock data, without involving the database, UI, or external APIs.

**Why chosen:** MuteMate's reward, shop, and game logic modules involve precise arithmetic and rule-based calculations. A logic error in badge eligibility or shop purchase validation would silently corrupt a child's progress. Testing in isolation catches these before any UI integration. The Speech to Sign pipeline similarly relies on deterministic normalization and lookup logic that must be verified independently.

**15 test suites conducted (80+ test cases):**

| # | Test Suite | Key Cases | Result |
|---|-----------|-----------|--------|
| 1 | Child Signup | Valid signup, duplicate username, weak password, missing fields | All Pass |
| 2 | Parent Signup + Child Linking | Valid child link, child not found, duplicate email | All Pass |
| 3 | Child Login | Valid credentials, wrong password, missing username/password | All Pass |
| 4 | Parent / Admin Login | Valid credentials, invalid email format, email not found | All Pass |
| 5 | Username Availability | Available, taken, case-insensitive match | All Pass |
| 6 | Badge Eligibility Calculation | Quiz count threshold, points threshold, gems threshold, perfect quiz flag | All Pass |
| 7 | Reward Claiming | Claim badge, claim milestone, already claimed, invalid ID, unauthorized user | All Pass |
| 8 | Shop Purchase Validation | Sufficient coins/gems, insufficient balance, item already owned, free item, invalid item ID | All Pass |
| 9 | Certificate Generation | Valid data, missing name, missing date, very long name | All Pass |
| 10 | Password Validation | Valid, too short, too long, no letters, empty | All Pass |
| 11 | Email Format Validation | Valid, missing @, missing domain, empty | All Pass |
| 12 | Currency Balance Check | Sufficient, insufficient, exact balance, zero balance | All Pass |
| 13 | GameLogicService | Level 1–10 word lists are non-empty, card pairs generated correctly, GIF and image assets paired | All Pass |
| 14 | TextNormalizer (Speech to Sign) | Contraction expansion, punctuation removal, empty string, mixed case, multiple spaces, numeric digits | All Pass |
| 15 | AslLookupService (Speech to Sign) | Single word → correct letter SignEntry list, multi-word input, unknown character skipped, case-insensitive lookup, empty input | All Pass |

**TextNormalizer test detail (Suite 14):**

| # | Test Case | Input | Expected Output | Result |
|---|-----------|-------|-----------------|--------|
| 1 | Contraction expansion | "I don't know" | ["i", "do", "not", "know"] | Pass |
| 2 | Punctuation removal | "Hello, world!" | ["hello", "world"] | Pass |
| 3 | Empty string | "" | [] | Pass |
| 4 | Mixed case | "HOW ARE You" | ["how", "are", "you"] | Pass |
| 5 | Multiple spaces | "hi   there" | ["hi", "there"] | Pass |
| 6 | Numeric digits | "I have 2 cats" | ["i", "have", "2", "cats"] | Pass |

**AslLookupService test detail (Suite 15):**

| # | Test Case | Input | Expected Output | Result |
|---|-----------|-------|-----------------|--------|
| 1 | Single word fingerspelling | ["cat"] | SignEntry list: [C, A, T] each with Lifeprint GIF URL | Pass |
| 2 | Multi-word input | ["hi", "bye"] | SignEntry list: [H, I, B, Y, E] | Pass |
| 3 | Unknown character skipped | ["c@t"] | SignEntry list: [C, T] (@ skipped) | Pass |
| 4 | Case-insensitive lookup | ["CAT"] | Same result as ["cat"] | Pass |
| 5 | Empty word list | [] | Empty SignEntry list returned | Pass |

---

## 2. Functional Testing

Functional testing validates complete user-facing flows on the live application, connected to the real Supabase database. Both valid and invalid scenarios were tested across all user roles (child, parent, admin).

**Why chosen:** Unit tests cannot verify multi-step user journeys. A child completing a game, earning a reward, and having their parent see that update on the parent dashboard requires the full system running end to end. Functional testing confirms that every screen and flow behaves correctly from the user's perspective.

**25 test cases conducted:**

| # | Module | Test Scenario | Result |
|---|--------|--------------|--------|
| 1 | Authentication | Child valid signup → redirects to child dashboard | Pass |
| 2 | Authentication | Parent signup with valid child username → parent dashboard loads with child data | Pass |
| 3 | Authentication | Parent signup with non-existent child username → "Child username not found" error | Pass |
| 4 | Authentication | Forgot password → reset email sent → password updated successfully | Pass |
| 5 | Authentication | Admin login → admin dashboard loads with management links | Pass |
| 6 | Parent Dashboard | Parent logs in → child points, gems, badges, games played, lectures watched shown correctly | Pass |
| 7 | Lecture Module | Open Lecture 1A → video plays with seek bar and fullscreen controls | Pass |
| 8 | Lecture Module | All 7 lecture videos (1A–1E, 2A–2B) open and play without errors | Pass |
| 9 | Sign Matcher Game | Play Level 1 → match all card pairs → win dialog shown → points and gems awarded | Pass |
| 10 | Sign Matcher Game | Level 2 locked until Level 1 completed → level map shows correct lock state | Pass |
| 11 | Celestial Connection Game | Open Stellar Map → select Level 1 → connect all sign orbs correctly → win dialog shown | Pass |
| 12 | Celestial Connection Game | Incorrect orb connection → no match → no progression | Pass |
| 13 | Quiz Module | Face verification passes → quiz questions load and can be answered | Pass |
| 14 | Quiz Module | Face verification fails → quiz access denied, redirected back | Pass |
| 15 | Reward Claiming | Claim badge reward → points and gems balance updated in HUD | Pass |
| 16 | Milestones | Complete 5 game levels → milestone unlocked → milestone screen shows completion | Pass |
| 17 | Shop | Purchase item with sufficient gems → item added to inventory | Pass |
| 18 | Shop | Purchase with insufficient balance → "Insufficient gems" error shown | Pass |
| 19 | Avatar | Equip purchased hat from inventory → avatar updates immediately on screen | Pass |
| 20 | Avatar | Open avatar gallery → select new base character → character updated on dashboard | Pass |
| 21 | Certificate | Milestone achieved → certificate screen shows downloadable PNG with child name and date | Pass |
| 22 | Face Enrollment | Capture face → 128-dimensional embedding stored in Supabase | Pass |
| 23 | Face Verification | Correct child scanned → Euclidean distance < 0.45 → access granted | Pass |
| 24 | Face Verification | Different person scanned → no match → access denied | Pass |
| 25 | Speech to Sign | Speak "Hello" → H, E, L, L, O fingerspelling GIFs displayed in sequence | Pass |

**Speech to Sign additional cases:**

| # | Test Scenario | Expected Behaviour | Result |
|---|--------------|-------------------|--------|
| 1 | Speak contraction "I don't know" | Normalized to "I do not know" → all letters fingerspelled | Pass |
| 2 | Microphone permission denied | Error: "Microphone permission denied or speech engine unavailable" | Pass |
| 3 | Speak then tap Clear | Transcript and sign queue reset to empty | Pass |
| 4 | Tap Next during display | Advances to next letter in the sign queue | Pass |

**SignBuddy AI Chatbot additional cases:**

| # | Test Scenario | Expected Behaviour | Result |
|---|--------------|-------------------|--------|
| 1 | Type "How do I sign Hello?" | AI returns step-by-step sign instructions + GIF of the sign displayed in chat | Pass |
| 2 | Type a non-ASL question | AI responds helpfully and redirects to ASL-related guidance | Pass |
| 3 | Send empty message | Send button disabled, no request sent | Pass |

---

## 3. Integration Testing

Integration testing verifies that separate modules and system layers communicate correctly with each other.

**Why chosen:** MuteMate has three backend systems — Flutter UI, Supabase (PostgreSQL + Auth + RLS), and the Speech to Sign pipeline — that must exchange data in real time. Errors at system boundaries (e.g., a Row Level Security policy blocking data, a video codec failing on Chrome, or a GIF loading race condition) are only discoverable at this level.

**10 integration tests conducted:**

| # | Integration Test | Modules Involved | Result |
|---|-----------------|-----------------|--------|
| 1 | Game completion triggers reward | Sign Matcher / Celestial Game → RewardService → `user_rewards` table updated | Pass |
| 2 | Reward claim updates child HUD | RewardService → `pending_rewards` → child dashboard points/gems counter refreshed | Pass |
| 3 | Reward data appears on parent dashboard | RewardService → Supabase RPC `get_child_dashboard_stats` → Parent Dashboard UI | Pass |
| 4 | Shop purchase deducts currency and adds to inventory | ShopService → `user_rewards` (deduct) + `user_inventory` (insert) | Pass |
| 5 | Face verification gates quiz | FaceService (Euclidean distance check) → QuizScreen navigation guard | Pass |
| 6 | Badge unlocked after game milestone | Game Module → `user_progress` table → BadgeService eligibility check → badge awarded | Pass |
| 7 | SignBuddy fetches GIF after AI response | SignBuddyService (Gemini API) → GiphyService (GIPHY API) → Chat UI renders GIF | Pass |
| 8 | Lecture video streams from AI server | LectureVideoScreen → chewie player → FastAPI `/lectures` static file endpoint | Pass |
| 9 | Speech to Sign full pipeline | SpeechRecognitionService → TextNormalizer → AslLookupService → SignDisplay renders GIF sequence | Pass |
| 10 | Parent dashboard + child cross-role data | Parent (different Supabase auth user) → RPC (SECURITY DEFINER) → reads child's `user_rewards`, `user_progress`, `user_badges` safely | Pass |

**Real defects discovered and fixed during integration testing:**

| # | Defect Found | Fix Applied |
|---|-------------|------------|
| 1 | Supabase RLS blocked parent from reading child's reward data | Created SECURITY DEFINER RPC function `get_child_dashboard_stats` to bypass per-table RLS |
| 2 | Lecture videos not playing on Chrome (H.265 codec unsupported) | Re-encoded all 7 lecture MP4s to H.264 using ffmpeg |
| 3 | Game reward transactions failing silently (missing INSERT RLS policy) | Added INSERT RLS policy for `reward_transactions` table for child users |
| 4 | Speech to Sign GIFs stalled on slow network (waited for all letters before displaying) | Added progressive display — each letter GIF renders as soon as it resolves via `onProgress` callback |

---

## Summary

| Testing Layer | Suites / Tests | Test Cases | All Passed |
|--------------|---------------|------------|------------|
| Unit Testing | 15 suites | 80+ cases | Yes |
| Functional Testing | 25 core + 7 additional | 32 cases | Yes |
| Integration Testing | 10 tests | 10 cases | Yes |
