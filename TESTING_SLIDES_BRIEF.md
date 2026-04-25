# TESTING TECHNIQUES — PRESENTATION SLIDES BRIEF
## MuteMate FYP | Teacher Requirement Point 7

---

## INSTRUCTIONS FOR CLAUDE

Generate presentation slides ONLY for the Testing Techniques section of an FYP evaluation presentation. This maps to teacher requirement point 7:

> "7. Testing Techniques Used. Explain the unit testing & integration testing techniques followed. Justify why a specific testing technique was chosen. Mention any test cases or test results for validation."

**Target:** 4–5 slides total for this section.
**Tone:** Academic, formal, concise bullet points.
**Audience:** University faculty evaluation committee.

---

## PROJECT CONTEXT

**Project Name:** MuteMate — AI-Powered Sign Language Learning App for Children
**Stack:** Flutter (frontend), Supabase/PostgreSQL (database), Python FastAPI (AI server)
**Testing was done on:** Authentication flows, reward/gamification logic, shop purchases, face recognition, game completion, translator, and cross-module data flow.

---

## SLIDE 1 — Testing Strategy Overview

**Title:** Testing Strategy

**Content:**
- MuteMate followed a 3-layer testing approach:
  1. **Unit Testing** — Individual service functions tested in isolation using mock data
  2. **Functional Testing** — End-to-end user-facing flows tested on the live app
  3. **Integration Testing** — Cross-module interactions tested (e.g., game → reward → dashboard)

**Why this approach was chosen:**
- MuteMate has three separate backend systems (Flutter, Supabase, FastAPI) — bugs can appear at any layer
- Unit tests catch logic errors early before they affect the UI (e.g., a wrong balance calculation silently corrupting a child's points)
- Functional tests confirm that multi-step user flows (signup → play → earn rewards) behave correctly from the user's perspective
- Integration tests verify that data flows correctly across module boundaries — critical because rewards, games, lectures, and the parent dashboard are all interconnected

---

## SLIDE 2 — Unit Testing

**Title:** Unit Testing

**What was tested:** Service functions in isolation using mock/hardcoded input data — no database or UI required.

**12 Unit Test Suites conducted (60+ test cases total):**

| Test Suite | Sample Cases Tested | Outcome |
|-----------|--------------------|----|
| Child Signup | Valid signup, duplicate username, weak password, missing fields | All Pass |
| Parent Signup + Child Linking | Valid child link, child username not found, duplicate email | All Pass |
| Child Login | Valid credentials, wrong password, missing username/password | All Pass |
| Parent / Admin Login | Valid credentials, invalid email format, email not found | All Pass |
| Username Availability | Available username, taken username, case-insensitive match | All Pass |
| Badge Eligibility Calculation | Quiz count threshold, points threshold, gems threshold, perfect quiz flag | All Pass |
| Reward Claiming | Claim badge, claim milestone, already claimed, unauthorized user | All Pass |
| Shop Purchase Validation | Sufficient coins/gems, insufficient balance, item already owned, free item | All Pass |
| Certificate Generation | Valid data, missing name, missing date, very long name | All Pass |
| Password Validation | Valid, too short, too long, no letters, empty | All Pass |
| Email Format Validation | Valid, missing @, missing domain, empty | All Pass |
| Currency Balance Check | Sufficient, insufficient, exact balance, zero balance | All Pass |

**Justification for Unit Testing:**
MuteMate's reward and shop modules involve precise arithmetic — wrong point deductions or badge eligibility errors would silently corrupt a child's progress. Unit tests with mock data catch these before any UI integration, making debugging faster and cheaper.

---

## SLIDE 3 — Functional Testing

**Title:** Functional Testing

**What was tested:** Complete user-facing flows on the live Flutter app connected to Supabase and FastAPI.

**15 Functional Test Cases (selected):**

| User Flow | Test Scenario | Result |
|-----------|--------------|--------|
| Child Registration | Valid signup → redirect to dashboard | Pass |
| Parent Registration | Signup with child username link → parent dashboard loads | Pass |
| Parent Registration | Non-existent child username → error message shown | Pass |
| Quiz Completion | Complete quiz → points awarded → badge popup shown | Pass |
| Reward Claiming | Claim badge reward → points and gems balance updated | Pass |
| Shop Purchase | Buy item with sufficient gems → item added to inventory | Pass |
| Shop Purchase | Buy with insufficient balance → "Insufficient gems" error | Pass |
| Avatar Equip | Equip purchased hat → avatar updates on screen immediately | Pass |
| Certificate | Unlock certificate → PNG certificate downloadable | Pass |
| Face Enrollment | Capture face → 128-dim embedding stored in Supabase | Pass |
| Face Verification | Correct child → match (Euclidean distance < 0.45) → quiz access granted | Pass |
| Face Verification | Different child → no match → quiz access denied | Pass |
| Sign Translator | Upload sign video → Gemini returns text → TTS plays audio | Pass |
| Lecture Playback | Open Lecture 1A → video plays with seek and fullscreen controls | Pass |
| Sign Matcher Game | Play Level 1 → complete all pairs → points and gems awarded | Pass |

**Justification for Functional Testing:**
A unit test cannot verify that a child's game score correctly appears on the parent dashboard. Only end-to-end functional testing can confirm that the full user journey — from action to reward to monitoring — works correctly.

---

## SLIDE 4 — Integration Testing

**Title:** Integration Testing

**What was tested:** Data flow and communication across multiple modules and system layers simultaneously.

**8 Integration Tests conducted:**

| Integration Test | Modules Involved | Result |
|-----------------|-----------------|--------|
| Game completion triggers reward | Game Module → RewardService → `user_rewards` table in Supabase | Pass |
| Reward claim updates parent dashboard | RewardService → Supabase RPC `get_child_dashboard_stats` → Parent Dashboard UI | Pass |
| Shop purchase deducts currency and adds to inventory | ShopService → `user_rewards` + `user_inventory` tables | Pass |
| Face verification gates quiz access | FaceService → QuizScreen navigation guard | Pass |
| Parent dashboard reads child's data safely | Parent Dashboard → Supabase RPC (SECURITY DEFINER bypasses RLS) → child's tables | Pass |
| Translator sends video to AI server and plays audio | FeatureTranslatorScreen → FastAPI `/analyze` → audioplayers | Pass |
| SignBuddy fetches GIF after AI response | SignBuddyService (Gemini) → GiphyService → Chat UI renders GIF | Pass |
| Lecture video streams from AI server | LectureVideoScreen → chewie player → FastAPI `/lectures` static endpoint | Pass |

**Justification for Integration Testing:**
MuteMate has three separate backend systems — Flutter, Supabase, and FastAPI — that must exchange data in real time. Errors at system boundaries (e.g., Row Level Security blocking parent from reading child's data, video codec incompatibility crashing lecture playback on Chrome) were only discovered and fixed through integration-level testing.

---

## SLIDE 5 — Testing Summary

**Title:** Testing Summary

| Testing Layer | Suites / Tests | Test Cases | All Passed? |
|--------------|---------------|------------|-------------|
| Unit Testing | 12 suites | 60+ cases | Yes |
| Functional Testing | 15 flows | 15 cases | Yes |
| Integration Testing | 8 tests | 8 cases | Yes |

**Key Takeaways:**
- All test cases passed with no outstanding failures
- Testing covered authentication, gamification logic, shop purchases, face recognition, AI translation, lecture playback, and cross-module data flow
- The 3-layer approach ensured both micro-level correctness (unit) and macro-level system reliability (integration)
- Real defects caught and fixed during testing:
  - RLS policy blocking parent from reading child's reward data → fixed with Supabase RPC function
  - Lecture videos not playing on Chrome due to H.265 codec → re-encoded to H.264 using ffmpeg
  - Game reward transactions failing silently due to missing INSERT RLS policy → policy added
