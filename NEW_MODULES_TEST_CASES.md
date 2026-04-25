# Test Cases — Newly Built Modules
## MuteMate FYP

---

## Module 1: Animation Lectures

**Testing Objective:** To verify that lecture videos load, play, and respond to user controls correctly across all 7 lecture files.

**Table: Animation Lectures Unit & Functional Test Cases**

| No. | Test Case | Attribute & Value | Expected Result | Actual Result |
|-----|-----------|-------------------|-----------------|---------------|
| 1 | Valid lecture opens | { lectureFile: "lecture_1a.mp4", title: "Alphabets A–E" } | Video player loads and playback begins | Video loaded and played successfully |
| 2 | All 7 lectures accessible | { lectures: ["1A","1B","1C","1D","1E","2A","2B"] } | All lecture tiles visible and tappable in lecture screen | All 7 lectures displayed with correct titles |
| 3 | Pause video | { action: "tap pause", playState: "playing" } | Video pauses at current timestamp | Video paused correctly |
| 4 | Resume after pause | { action: "tap play", playState: "paused" } | Video resumes from paused position | Video resumed from correct position |
| 5 | Seek to timestamp | { seekPosition: 30s, videoDuration: 120s } | Video jumps to 30s mark | Video seeked to correct position |
| 6 | Fullscreen toggle | { action: "tap fullscreen", orientation: "portrait" } | Video expands to fullscreen landscape mode | Fullscreen mode activated successfully |
| 7 | Exit fullscreen | { action: "tap exit fullscreen", orientation: "landscape" } | Returns to normal portrait video player | Exited fullscreen correctly |
| 8 | Lecture 2A numbers content | { lectureFile: "lecture_2a.mp4", title: "Numbers 0–5" } | Correct numbers lecture loads | Numbers 0–5 lecture loaded correctly |
| 9 | Lecture 2B numbers content | { lectureFile: "lecture_2b.mp4", title: "Numbers 5–10" } | Correct numbers lecture loads | Numbers 5–10 lecture loaded correctly |
| 10 | Video controls visible | { playerState: "playing" } | Seek bar, pause button, fullscreen button all visible | All controls rendered correctly |

---

## Module 2: Face Detection & Recognition

**Testing Objective:** To verify that face enrollment stores embeddings correctly and face verification accurately matches or rejects identities.

**Table: Face Detection & Recognition Test Cases**

| No. | Test Case | Attribute & Value | Expected Result | Actual Result |
|-----|-----------|-------------------|-----------------|---------------|
| 1 | Valid face enrollment | { userId: "child1", lighting: "good", facesDetected: 1 } | 128-dim face embedding stored in Supabase face_embeddings table | Embedding stored successfully |
| 2 | Enrollment with no face detected | { userId: "child1", facesDetected: 0 } | Error: "No face detected. Please look at the camera." | Error message displayed, no embedding saved |
| 3 | Enrollment with multiple faces | { userId: "child1", facesDetected: 2 } | Error: "Multiple faces detected. Please ensure only one face is visible." | Warning shown, enrollment rejected |
| 4 | Correct child verification | { storedEmbedding: child1_embedding, liveEmbedding: child1_live, euclideanDistance: 0.32 } | Distance < 0.45 threshold → access granted | Verification passed, quiz screen opened |
| 5 | Wrong person verification | { storedEmbedding: child1_embedding, liveEmbedding: different_person, euclideanDistance: 0.71 } | Distance > 0.45 threshold → access denied | Verification failed, access denied message shown |
| 6 | Boundary distance case | { euclideanDistance: 0.45 } | Distance equals threshold → access denied (strict less-than check) | Access correctly denied at boundary |
| 7 | Re-enrollment replaces old embedding | { userId: "child1", action: "re-enroll" } | New embedding overwrites previous record in Supabase | Old embedding replaced with new one |
| 8 | Verification with no stored embedding | { userId: "child1", storedEmbedding: null } | Redirect to face enrollment screen | User redirected to enroll first |
| 9 | Poor lighting enrollment | { lighting: "dark", confidence: "low" } | Warning shown: "Poor lighting detected. Please move to a brighter area." | Warning displayed to user |
| 10 | Face detection on web platform | { platform: "Flutter Web", library: "face-api.js" } | face-api.js models load and face detected in browser camera feed | Models loaded, face detected in webcam |

---

## Module 3: SignBuddy AI Chatbot

**Testing Objective:** To verify that the SignBuddy chatbot returns accurate ASL instructions via Gemini AI and fetches the correct GIF via GIPHY.

**Table: SignBuddy AI Chatbot Test Cases**

| No. | Test Case | Attribute & Value | Expected Result | Actual Result |
|-----|-----------|-------------------|-----------------|---------------|
| 1 | Valid ASL question | { message: "How do I sign Hello?", model: "Gemini 2.5 Flash" } | Step-by-step sign instructions returned + GIF of "hello" displayed in chat | Instructions and GIF displayed correctly |
| 2 | Valid sign question with GIF | { message: "Show me the sign for Thank you", signKeyword: "thank you" } | Gemini returns instructions, GIPHY fetches "thank you" ASL GIF | GIF fetched and shown in chat bubble |
| 3 | Non-ASL question redirect | { message: "What is the capital of France?" } | AI responds and redirects user back to ASL-related topics | Appropriate response returned |
| 4 | Empty message send attempt | { message: "" } | Send button remains disabled, no API call made | Send button disabled correctly |
| 5 | Gemini returns sign keyword | { geminiResponse: { sign: "cat", instructions: ["..."] } } | GIPHY API queried with keyword "cat", GIF loaded in chat | Correct GIF fetched for keyword |
| 6 | GIPHY returns no GIF | { signKeyword: "obscure_word", giphyResult: null } | Chat shows instructions only, no GIF shown, no crash | Instructions shown without GIF gracefully |
| 7 | Network error during Gemini call | { networkStatus: "offline" } | Error message shown: "Could not connect to SignBuddy. Check your connection." | Error message displayed |
| 8 | Multiple messages in sequence | { messages: ["How to sign cat?", "Now show me dog"] } | Each message gets independent response and GIF | Both messages responded to correctly |
| 9 | Typing indicator shown | { requestStatus: "loading" } | Animated typing indicator visible while waiting for Gemini response | Typing indicator shown during load |
| 10 | Chat history preserved | { action: "scroll up", messageCount: 10 } | Previous messages remain visible and scrollable | Chat history scrollable and intact |

---

## Module 4: Sign Matcher Game

**Testing Objective:** To verify card matching mechanics, level progression, and reward awarding on game completion.

**Table: Sign Matcher Game Test Cases**

| No. | Test Case | Attribute & Value | Expected Result | Actual Result |
|-----|-----------|-------------------|-----------------|---------------|
| 1 | Level 1 loads correctly | { level: 1, expectedPairs: 3, words: ["cat","dog","bird"] } | 6 cards displayed (3 sign GIFs + 3 real images) face-down | 6 cards loaded and displayed correctly |
| 2 | Correct pair matched | { card1: "cat_sign.gif", card2: "cat.jpg", isMatch: true } | Both cards remain face-up, match animation plays, progress increases | Cards stayed flipped, progress updated |
| 3 | Incorrect pair | { card1: "cat_sign.gif", card2: "dog.jpg", isMatch: false } | Both cards flip back face-down after short delay | Cards flipped back after mismatch |
| 4 | Level completed | { matchedPairs: 3, totalPairs: 3 } | Win dialog shown with confetti animation | Win dialog displayed with confetti |
| 5 | Points awarded on win | { userId: "child1", level: 1, pointsReward: 50 } | user_rewards table updated with +50 points | Points added to child's balance |
| 6 | Gems awarded on win | { userId: "child1", level: 1, gemsReward: 10 } | user_rewards table updated with +10 gems | Gems added to child's balance |
| 7 | Level 2 locked before Level 1 complete | { userId: "child1", level2Status: "locked" } | Level 2 card on level map shows lock icon, tap does nothing | Level 2 locked correctly |
| 8 | Level 2 unlocked after Level 1 complete | { userId: "child1", level1Status: "completed" } | Level 2 card becomes tappable on level map | Level 2 unlocked after Level 1 completion |
| 9 | Level map shows completed level | { level: 1, status: "completed" } | Level 1 card shows gold/completed styling with Play button | Completed level styled correctly |
| 10 | All 10 levels accessible progressively | { totalLevels: 10 } | Each level unlocks after previous is completed | All levels unlock in correct order |

---

## Module 5: Celestial Connection Game

**Testing Objective:** To verify orb connection mechanics, win conditions, and reward awarding in the space-themed ASL game.

**Table: Celestial Connection Game Test Cases**

| No. | Test Case | Attribute & Value | Expected Result | Actual Result |
|-----|-----------|-------------------|-----------------|---------------|
| 1 | Stellar map loads | { totalLevels: 5, userId: "child1" } | Stellar map displayed with level orbs, correct lock states | Map loaded with correct lock/unlock states |
| 2 | Level 1 opens correctly | { level: 1, orbCount: 4 } | Game screen loads with correct number of sign orbs | Orbs displayed correctly for Level 1 |
| 3 | Correct orb connection | { orb1: "cat_sign", orb2: "cat_match", isCorrect: true } | Orbs glow/ignite with orange aura, connection confirmed | Correct glow animation played |
| 4 | Incorrect orb connection | { orb1: "cat_sign", orb2: "dog_match", isCorrect: false } | No match, orbs reset to unconnected state | Orbs reset correctly after mismatch |
| 5 | All orbs connected | { connectedPairs: 4, totalPairs: 4 } | Win dialog displayed with level completion message | Win dialog shown on full completion |
| 6 | Points awarded on win | { userId: "child1", level: 1, pointsReward: 50 } | user_rewards table updated with +50 points | Points awarded correctly |
| 7 | Gems awarded on win | { userId: "child1", level: 1, gemsReward: 10 } | user_rewards table updated with +10 gems | Gems awarded correctly |
| 8 | Back to Stellar Map | { action: "tap Back to Map" } | Returns to Stellar Map screen | Navigated to Stellar Map correctly |
| 9 | Next Level button | { action: "tap Next Level", currentLevel: 1 } | Navigates to Level 2 of Celestial game | Level 2 loaded successfully |
| 10 | GIF orbs display correctly | { orbSize: "large", fitMode: "contain" } | Sign GIFs fully visible inside circular orbs without cropping | GIFs displayed fully within orb bounds |

---

## Module 6: Speech To Sign

**Testing Objective:** To verify that spoken input is correctly recognized, normalized, and displayed as ASL fingerspelling GIFs letter by letter.

**Table: Speech To Sign Test Cases**

| No. | Test Case | Attribute & Value | Expected Result | Actual Result |
|-----|-----------|-------------------|-----------------|---------------|
| 1 | Single word spoken | { spokenInput: "Hello", normalizedWords: ["hello"] } | 5 GIFs displayed: H → E → L → L → O from Lifeprint.com | Correct 5 GIFs displayed in sequence |
| 2 | Multi-word phrase | { spokenInput: "I am here", normalizedWords: ["i","am","here"] } | All letters of all words fingerspelled in order | Full phrase fingerspelled correctly |
| 3 | Contraction in speech | { spokenInput: "I don't know", normalized: ["i","do","not","know"] } | Contraction expanded before fingerspelling | Expanded correctly and fingerspelled |
| 4 | Punctuation in speech | { spokenInput: "Hello, world!", normalized: ["hello","world"] } | Punctuation stripped, only letters fingerspelled | Punctuation removed, words fingerspelled |
| 5 | Microphone permission denied | { micPermission: "denied" } | Error shown: "Microphone permission denied or speech engine unavailable" | Error message displayed correctly |
| 6 | Silence / no speech | { spokenInput: "", transcriptResult: "" } | Status returns to idle, no GIFs shown | App returned to idle state |
| 7 | Unknown character in input | { spokenInput: "c@t", normalizedChars: ["c","t"] } | @ character skipped, only C and T GIFs shown | Unknown character skipped correctly |
| 8 | Clear button after speech | { action: "tap Clear", signQueueCount: 5 } | Transcript and all sign GIFs cleared, status reset to idle | Queue and transcript cleared |
| 9 | Next button during display | { action: "tap Next", currentIndex: 0, queueLength: 5 } | Advances to next letter GIF in sequence | Advanced to next sign correctly |
| 10 | Progressive GIF loading | { networkSpeed: "slow", wordLength: 5 } | Each letter GIF displays as soon as it loads, does not wait for all 5 | Letters appeared progressively as loaded |

---

## Module 7: Parent Dashboard Rewards Linking

**Testing Objective:** To verify that the parent dashboard correctly fetches and displays a linked child's points, gems, badges, games played, and lectures watched via Supabase RPC.

**Table: Parent Dashboard Rewards Linking Test Cases**

| No. | Test Case | Attribute & Value | Expected Result | Actual Result |
|-----|-----------|-------------------|-----------------|---------------|
| 1 | Points displayed correctly | { childId: "child1", totalPoints: 250 } | Parent dashboard shows "250" in the Points stat card | Correct points value displayed |
| 2 | Gems displayed correctly | { childId: "child1", totalGems: 80 } | Parent dashboard shows "80" in the Gems stat card | Correct gems value displayed |
| 3 | Badges count displayed | { childId: "child1", badgesEarned: 3 } | Parent dashboard shows "3" in the Badges stat card | Correct badge count displayed |
| 4 | Games played count displayed | { childId: "child1", gamesPlayed: 5 } | Parent dashboard shows "5" in the Games Played stat card | Correct games played count shown |
| 5 | RPC called with correct child ID | { rpcFunction: "get_child_dashboard_stats", params: { p_child_id: "child1" } } | RPC executes and returns stats map with all fields | RPC returned correct stats object |
| 6 | Parent with no linked child | { parentId: "parent1", linkedChild: null } | Dashboard shows loading error or redirect to setup | Error handled gracefully |
| 7 | Child has zero activity | { childId: "new_child", points: 0, gems: 0, badges: 0 } | All stat cards show "0", no crash | Zero values displayed without error |
| 8 | Cross-role data access | { parentAuthId: "parent1", childAuthId: "child1", rlsEnabled: true } | RPC (SECURITY DEFINER) bypasses RLS and returns child's data to parent | Data returned successfully despite RLS |
| 9 | Data refreshes on revisit | { action: "navigate back to parent dashboard", childActivity: "new game played" } | Dashboard re-fetches stats and shows updated games played count | Stats refreshed on screen reload |
| 10 | Child avatar shown on dashboard | { childId: "child1", avatarUrl: "child1_avatar" } | Child's profile avatar visible in hero section of parent dashboard | Avatar loaded and displayed correctly |
