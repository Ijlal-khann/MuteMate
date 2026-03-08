# Chapter 5: Testing and Evaluation

This chapter presents the testing and evaluation activities carried out to validate the functionality, performance, and reliability of the MuteMate system. Once the system was fully implemented, several testing techniques were applied to ensure that all components worked as intended and that the system successfully met the functional and non-functional requirements defined earlier in the SRS.

Testing plays a critical role in identifying hidden defects, verifying system behavior, and ensuring that the entire application, across frontend (Flutter), backend (Supabase), and database layers (PostgreSQL), operates smoothly before deployment. The testing process included unit testing, functional testing, business rules testing, and integration testing, each performed in depth to ensure overall system quality. These tests helped verify business workflows such as user registration, authentication, quiz completion, reward claiming, shop purchases, avatar customization, certificate generation, and parent-child relationship management. The results of these tests provide confidence that the system is stable, accurate, and ready for real-world deployment.

## 5.1 Unit Testing

Unit testing verifies the smallest testable components of the software (such as individual functions, methods, services, or utilities) in isolation. The purpose is to ensure that each unit performs correctly and consistently, independent of other modules or system-wide interactions. By testing units separately, defects can be identified early, making debugging easier and improving overall system reliability.

Unit tests were primarily conducted on service functions such as badge eligibility calculations, reward claiming logic, shop purchase validation, certificate generation, username validation, password verification, and authentication flows. These tests were executed using mock data to ensure predictable behavior and to validate edge cases without depending on the database, external APIs, or the full application environment.

### Unit Testing 1: Child Signup

**Testing Objective:** To ensure the child signup function validates input, checks username availability, and creates a child user record correctly.

**Table 5-1: Child Sign Up Unit Test**

| No. | Test Case | Attribute & Value | Expected Result | Actual Result |
|-----|-----------|-------------------|-----------------|---------------|
| 1 | Valid signup | { name: "Ali", username: "alikid123", password: "password123", email: auto-generated } | Child record created with username | Child created successfully and username stored |
| 2 | Missing name | { username: "alikid123", password: "password123" } | Validation error | Request rejected with "Name is required" |
| 3 | Missing username | { name: "Ali", password: "password123" } | Validation error | Request rejected with "Username is required" |
| 4 | Username already exists | { username: already taken } | Reject with "Username already taken" | Returns "This username is already taken. Please choose a different username." |
| 5 | Invalid username format | { username: "a" } (too short) | Reject | Returns "Username must be at least 3 characters" |
| 6 | Missing password | { name: "Ali", username: "alikid123" } | Validation error | Request rejected with "Password is required" |
| 7 | Weak password | { password: "123" } | Reject | Returns "Password must be at least 6 characters" |

### Unit Testing 2: Parent Signup with Child Linking

**Testing Objective:** To verify that parent signup validates child username linking and creates parent-child relationship correctly.

**Table 5-2: Parent Sign Up Unit Test**

| No. | Test Case | Attribute & Value | Expected Result | Actual Result |
|-----|-----------|-------------------|-----------------|---------------|
| 1 | Valid signup with child linking | { name: "Ahmed", email: "ahmed@mail.com", password: "password123", childUsername: "alikid123" } | Parent created and linked to child | Parent account created and linked successfully |
| 2 | Missing child username | { name: "Ahmed", email: "ahmed@mail.com", password: "password123" } | Validation error | Request rejected with "Child username is required" |
| 3 | Child username not found | { childUsername: "nonexistent" } | Reject | Returns "Child username not found. Please ensure your child has already registered." |
| 4 | Missing email | { name: "Ahmed", password: "password123", childUsername: "alikid123" } | Validation error | Request rejected with "Email is required" |
| 5 | Invalid email format | { email: "ahmed.com" } | Reject | Returns "Invalid email format" |
| 6 | Duplicate email | { email: already exists } | Reject | Returns "Email already registered" |

### Unit Testing 3: Child Login

**Testing Objective:** To ensure children can log in using their username and password.

**Table 5-3: Child Login Unit Test**

| No. | Test Case | Attribute & Value | Expected Result | Actual Result |
|-----|-----------|-------------------|-----------------|---------------|
| 1 | Valid credentials | { username: "alikid123", password: "password123" } | Return auth token | Authentication successful and token generated |
| 2 | Username not found | { username: "unknown" } | Return "User not found" | Returns "User not found" |
| 3 | Wrong password | { username: "alikid123", password: "wrongpass" } | Return "Invalid password" | Returns "Invalid login credentials" |
| 4 | Missing username | { password: "password123" } | Validation error | Request rejected with "Username is required" |
| 5 | Missing password | { username: "alikid123" } | Validation error | Request rejected with "Password is required" |

### Unit Testing 4: Parent/Admin Login

**Testing Objective:** To verify that parents and admins can log in using email and password.

**Table 5-4: Parent/Admin Login Unit Test**

| No. | Test Case | Attribute & Value | Expected Result | Actual Result |
|-----|-----------|-------------------|-----------------|---------------|
| 1 | Valid parent credentials | { email: "ahmed@mail.com", password: "password123", role: "parent" } | Return auth token | Authentication successful and token generated |
| 2 | Valid admin credentials | { email: "admin@mutemate.com", password: "admin123", role: "admin" } | Return auth token | Admin authenticated successfully |
| 3 | Wrong password | { email: "ahmed@mail.com", password: "wrongpass" } | Reject | Returns "Invalid login credentials" |
| 4 | Invalid email format | { email: "ahmed.com" } | Reject | Returns "Invalid email format" |
| 5 | Email not found | { email: "unknown@mail.com" } | Reject | Returns "User not found" |

### Unit Testing 5: Username Availability Check

**Testing Objective:** To verify username availability validation works correctly.

**Table 5-5: Username Availability Check Unit Test**

| No. | Test Case | Attribute & Value | Expected Result | Actual Result |
|-----|-----------|-------------------|-----------------|---------------|
| 1 | Available username | { username: "newuser123" } | Return true | Returns true (username available) |
| 2 | Taken username | { username: "alikid123" } (already exists) | Return false | Returns false (username taken) |
| 3 | Case-insensitive check | { username: "AlIkId123" } (same as "alikid123") | Return false | Returns false (case-insensitive match) |

### Unit Testing 6: Badge Eligibility Calculation

**Testing Objective:** To ensure badge eligibility is calculated correctly based on user progress (quiz count, points, gems).

**Table 5-6: Badge Eligibility Calculation Unit Test**

| No. | Test Case | Attribute & Value | Expected Result | Actual Result |
|-----|-----------|-------------------|-----------------|---------------|
| 1 | Quiz count badge eligible | { userId: "user1", quizCount: 10, badgeRequirement: 5 } | Badge eligible | Badge marked as eligible |
| 2 | Quiz count badge not eligible | { userId: "user1", quizCount: 3, badgeRequirement: 5 } | Badge not eligible | Badge remains ineligible |
| 3 | Points badge eligible | { userId: "user1", totalPoints: 500, badgeRequirement: 300 } | Badge eligible | Badge marked as eligible |
| 4 | Gems badge eligible | { userId: "user1", totalGems: 100, badgeRequirement: 50 } | Badge eligible | Badge marked as eligible |
| 5 | Perfect quiz badge eligible | { userId: "user1", hasPerfectQuiz: true } | Badge eligible | Badge marked as eligible |
| 6 | Perfect quiz badge not eligible | { userId: "user1", hasPerfectQuiz: false } | Badge not eligible | Badge remains ineligible |

### Unit Testing 7: Reward Claiming

**Testing Objective:** To verify that reward claiming updates user balances and marks rewards as claimed correctly.

**Table 5-7: Reward Claiming Unit Test**

| No. | Test Case | Attribute & Value | Expected Result | Actual Result |
|-----|-----------|-------------------|-----------------|---------------|
| 1 | Claim badge reward | { userId: "user1", rewardId: "badge1", rewardType: "badge", pointsReward: 50, gemsReward: 10 } | Reward claimed, points and gems added, badge awarded | Reward claimed successfully, balances updated |
| 2 | Claim milestone reward | { userId: "user1", rewardId: "milestone1", rewardType: "milestone", pointsReward: 100 } | Reward claimed, points added | Reward claimed successfully |
| 3 | Already claimed reward | { rewardId: already claimed } | Reject | Returns "Reward already claimed" |
| 4 | Invalid reward ID | { rewardId: "nonexistent" } | Reject | Returns "Reward not found" |
| 5 | Insufficient validation | { userId: "user1", rewardId: "badge1" } but reward belongs to different user | Reject | Returns "Unauthorized access" |

### Unit Testing 8: Shop Purchase Validation

**Testing Objective:** To ensure shop purchase validates ownership, currency availability, and deducts correctly.

**Table 5-8: Shop Purchase Validation Unit Test**

| No. | Test Case | Attribute & Value | Expected Result | Actual Result |
|-----|-----------|-------------------|-----------------|---------------|
| 1 | Purchase with sufficient coins | { userId: "user1", itemId: "item1", priceCoins: 100, userBalance: 200 } | Purchase successful, coins deducted | Item purchased, balance updated to 100 |
| 2 | Purchase with sufficient gems | { userId: "user1", itemId: "item2", priceGems: 50, userGems: 100 } | Purchase successful, gems deducted | Item purchased, gems updated to 50 |
| 3 | Insufficient coins | { userId: "user1", itemId: "item1", priceCoins: 200, userBalance: 100 } | Reject | Returns "Insufficient coins" |
| 4 | Insufficient gems | { userId: "user1", itemId: "item2", priceGems: 100, userGems: 50 } | Reject | Returns "Insufficient gems" |
| 5 | Item already owned | { userId: "user1", itemId: "item1" } (already in inventory) | Return success without charge | Returns true (already owned) |
| 6 | Free item purchase | { itemId: "free_item", isFree: true } | Add to inventory without charge | Free item added to inventory |
| 7 | Invalid item ID | { itemId: "nonexistent" } | Reject | Returns "Item not found" |

### Unit Testing 9: Certificate Generation

**Testing Objective:** To verify certificate generation creates image correctly with user name and date.

**Table 5-9: Certificate Generation Unit Test**

| No. | Test Case | Attribute & Value | Expected Result | Actual Result |
|-----|-----------|-------------------|-----------------|---------------|
| 1 | Generate certificate with valid data | { childName: "Ali", date: "January 15, 2024" } | PNG image bytes generated | Certificate image generated successfully |
| 2 | Missing child name | { date: "January 15, 2024" } | Reject | Returns "Child name is required" |
| 3 | Missing date | { childName: "Ali" } | Reject | Returns "Date is required" |
| 4 | Long name handling | { childName: "Very Long Name That Exceeds Normal Length" } | Certificate generated with text wrapping | Certificate generated with proper text formatting |

### Unit Testing 10: Password Validation

**Testing Objective:** To ensure password validation enforces strength requirements.

**Table 5-10: Password Validation Unit Test**

| No. | Test Case | Attribute & Value | Expected Result | Actual Result |
|-----|-----------|-------------------|-----------------|---------------|
| 1 | Valid password | { password: "password123" } | Accept | Password accepted |
| 2 | Too short password | { password: "123" } | Reject | Returns "Password must be at least 6 characters" |
| 3 | Too long password | { password: >128 characters } | Reject | Returns "Password must be less than 128 characters" |
| 4 | Password without letters | { password: "123456" } | Reject | Returns "Password must contain at least one letter" |
| 5 | Empty password | { password: "" } | Reject | Returns "Password is required" |

### Unit Testing 11: Email Format Validation

**Testing Objective:** To verify email format validation works correctly.

**Table 5-11: Email Format Validation Unit Test**

| No. | Test Case | Attribute & Value | Expected Result | Actual Result |
|-----|-----------|-------------------|-----------------|---------------|
| 1 | Valid email | { email: "user@example.com" } | Accept | Email accepted |
| 2 | Invalid email format | { email: "user.com" } | Reject | Returns "Invalid email format" |
| 3 | Missing @ symbol | { email: "userexample.com" } | Reject | Returns "Invalid email format" |
| 4 | Missing domain | { email: "user@" } | Reject | Returns "Invalid email format" |
| 5 | Empty email | { email: "" } | Reject | Returns "Email is required" |

### Unit Testing 12: Currency Balance Check

**Testing Objective:** To verify currency balance validation works correctly for points and gems.

**Table 5-12: Currency Balance Check Unit Test**

| No. | Test Case | Attribute & Value | Expected Result | Actual Result |
|-----|-----------|-------------------|-----------------|---------------|
| 1 | Sufficient balance | { userId: "user1", requiredPoints: 50, currentPoints: 100 } | Return true | Returns true (sufficient balance) |
| 2 | Insufficient balance | { userId: "user1", requiredPoints: 200, currentPoints: 100 } | Return false | Returns false (insufficient balance) |
| 3 | Exact balance | { userId: "user1", requiredPoints: 100, currentPoints: 100 } | Return true | Returns true (exact balance sufficient) |
| 4 | Zero balance | { userId: "user1", requiredPoints: 50, currentPoints: 0 } | Return false | Returns false (insufficient balance) |

## 5.2 Functional Testing

Functional testing validates that the system modules work correctly as a whole, ensuring that the developed system meets all functional specifications and requirements outlined in earlier chapters. Unlike unit testing, which focuses on internal functions in isolation, functional testing evaluates end-to-end user-facing features through the system's UI and services.

During this phase, each core function of the MuteMate system such as user registration, authentication, quiz completion, reward earning and claiming, shop purchases, avatar customization, certificate generation, and parent-child relationship management, was tested to ensure that it behaves exactly as expected. Functional testing confirms that inputs produce the correct outputs, system flows execute without errors, and features operate according to the defined SRS use cases.

Testing was performed using the live Flutter application frontend, Supabase backend API endpoints, and the cloud-hosted PostgreSQL database to verify real interactions. Both valid and invalid test scenarios were used to confirm robustness, error handling, UI behavior, and compliance with business rules.

### Functional Test 1: Child Registration Flow

**Objective:** Verify that a child can sign up, create a username, and proceed to the dashboard.

**Table 5-13: Child Registration Flow Functional Test**

| No. | Test Case | Attribute & Value | Expected Result | Actual Result | Result |
|-----|-----------|-------------------|-----------------|---------------|--------|
| 1 | Child signup with valid information | Name: "Ali", Username: "alikid123", Password: "password123" | Redirect to child dashboard | Dashboard screen loaded successfully | Pass |
| 2 | Signup with existing username | Username: already taken | Display error "Username already taken" | "This username is already taken" message shown | Pass |
| 3 | Signup with invalid username | Username: "ab" (too short) | Display validation error | "Username must be at least 3 characters" shown | Pass |
| 4 | Signup with weak password | Password: "123" | Display validation error | "Password must be at least 6 characters" shown | Pass |
| 5 | Login after signup | Username: "alikid123", Password: "password123" | Redirect to dashboard | Dashboard screen loaded successfully | Pass |

### Functional Test 2: Parent Registration and Child Linking Flow

**Objective:** Ensure parent can sign up and link to their child's account correctly.

**Table 5-14: Parent Registration Flow Functional Test**

| No. | Test Case | Attribute & Value | Expected Result | Actual Result | Result |
|-----|-----------|-------------------|-----------------|---------------|--------|
| 1 | Parent signup with valid child username | Name: "Ahmed", Email: "ahmed@mail.com", Password: "password123", ChildUsername: "alikid123" | Parent created and linked to child, redirect to parent dashboard | Parent dashboard displayed with child's progress | Pass |
| 2 | Parent signup with non-existent child username | ChildUsername: "nonexistent" | Display error "Child username not found" | "Child username not found" message shown | Pass |
| 3 | Parent signup without child username | Missing childUsername field | Display validation error | "Child username is required" shown | Pass |
| 4 | Parent login after signup | Email: "ahmed@mail.com", Password: "password123" | Redirect to parent dashboard | Parent dashboard loaded successfully | Pass |
| 5 | View linked child's progress | Navigate to parent dashboard | Display child's avatar, points, gems, badges | Child's progress data displayed correctly | Pass |

### Functional Test 3: Quiz Completion and Reward Earning

**Objective:** Verify that completing a quiz awards points/gems and triggers badge eligibility checks.

**Table 5-15: Quiz Completion Flow Functional Test**

| No. | Test Case | Attribute & Value | Expected Result | Actual Result | Result |
|-----|-----------|-------------------|-----------------|---------------|--------|
| 1 | Complete quiz successfully | Quiz score: 80%, Questions answered: 8/10 | Points and gems awarded, badge eligibility checked | Points and gems added to balance, pending rewards created if eligible | Pass |
| 2 | Perfect quiz score (100%) | Quiz score: 100%, Questions answered: 10/10 | Perfect quiz badge eligibility triggered | Badge eligibility checked, pending reward created | Pass |
| 3 | Complete first quiz | First quiz completion | "First Steps" badge eligibility triggered | Badge eligibility checked, pending reward created | Pass |
| 4 | Complete 10 quizzes | Total quiz count reaches 10 | "Quiz Master" badge eligibility triggered | Badge eligibility checked, pending reward created | Pass |
| 5 | View updated balance | Navigate to dashboard | Points and gems balance updated | Balance displayed correctly with new amounts | Pass |

### Functional Test 4: Reward Claiming Flow

**Objective:** Ensure users can view and claim pending rewards correctly.

**Table 5-16: Reward Claiming Flow Functional Test**

| No. | Test Case | Attribute & Value | Expected Result | Actual Result | Result |
|-----|-----------|-------------------|-----------------|---------------|--------|
| 1 | View pending rewards | Navigate to Achievements screen | List of unclaimed rewards displayed | All pending rewards shown in cards | Pass |
| 2 | Claim single reward | Click "Claim" on badge reward | Reward claimed, points/gems added, confetti animation | Reward claimed successfully, balance updated, animation played | Pass |
| 3 | Claim all rewards | Click "Claim All" button | All pending rewards claimed | All rewards claimed, balances updated | Pass |
| 4 | View claimed reward history | Navigate to badges screen | Previously claimed badges displayed | Badge collection displayed correctly | Pass |
| 5 | Notification badge disappears | After claiming all rewards | Dashboard notification badge removed | Notification badge removed from dashboard | Pass |

### Functional Test 5: Shop Purchase Flow (Character Avatars)

**Objective:** Verify that purchasing character avatars deducts currency and adds items to inventory.

**Table 5-17: Shop Purchase Flow Functional Test**

| No. | Test Case | Attribute & Value | Expected Result | Actual Result | Result |
|-----|-----------|-------------------|-----------------|---------------|--------|
| 1 | Purchase character with coins | Item price: 100 coins, User balance: 200 coins | Item purchased, coins deducted, item added to inventory | Purchase successful, balance updated to 100, item in inventory | Pass |
| 2 | Purchase character with gems | Item price: 50 gems, User gems: 100 | Item purchased, gems deducted | Purchase successful, gems updated to 50 | Pass |
| 3 | Insufficient coins | Item price: 200 coins, User balance: 100 | Display error "Insufficient coins" | "Not enough coins" message shown | Pass |
| 4 | Purchase already owned item | Item already in inventory | Return success without charge | Item marked as owned, no charge | Pass |
| 5 | View purchased character | Navigate to avatar selection | Purchased character available | Character displayed in selection screen | Pass |

### Functional Test 6: Free Avatar Customization Flow

**Objective:** Ensure users can customize their free avatar and save changes.

**Table 5-18: Free Avatar Customization Flow Functional Test**

| No. | Test Case | Attribute & Value | Expected Result | Actual Result | Result |
|-----|-----------|-------------------|-----------------|---------------|--------|
| 1 | Access free customization | Navigate to Shop → Free tab | Avatar customizer displayed | Free customization interface shown | Pass |
| 2 | Change hair style | Select different hair option | Hair updated in preview | Avatar preview updated with new hair | Pass |
| 3 | Change eye color | Select different eye option | Eyes updated in preview | Avatar preview updated with new eyes | Pass |
| 4 | Save avatar changes | Click "Save" button | Avatar saved to database | Avatar saved successfully, changes persisted | Pass |
| 5 | View saved avatar on dashboard | Navigate to dashboard | Customized avatar displayed | Custom avatar shown correctly | Pass |

### Functional Test 7: Certificate Generation and Sharing

**Objective:** Verify that certificates can be generated and shared correctly.

**Table 5-19: Certificate Generation Flow Functional Test**

| No. | Test Case | Attribute & Value | Expected Result | Actual Result | Result |
|-----|-----------|-------------------|-----------------|---------------|--------|
| 1 | View earned certificates | Navigate to Certificates screen | List of certificates displayed | All earned certificates shown | Pass |
| 2 | Generate certificate image | Click "View" on certificate | Certificate image generated with child's name | Certificate PNG generated successfully | Pass |
| 3 | Share certificate | Click share button | Native share sheet displayed | Share options shown (WhatsApp, email, etc.) | Pass |
| 4 | Certificate with long name | Child name: "Very Long Name" | Certificate text formatted correctly | Certificate generated with proper text wrapping | Pass |
| 5 | Multiple certificates | User has 3 certificates | All certificates displayed in list | All certificates shown correctly | Pass |

### Functional Test 8: Parent Viewing Child Progress

**Objective:** Ensure parents can view their linked child's learning progress and achievements.

**Table 5-20: Parent Child Progress View Functional Test**

| No. | Test Case | Attribute & Value | Expected Result | Actual Result | Result |
|-----|-----------|-------------------|-----------------|---------------|--------|
| 1 | View child's avatar | Navigate to parent dashboard | Child's customized avatar displayed | Child avatar shown correctly | Pass |
| 2 | View child's statistics | Check dashboard stats | Lessons completed and average score shown | Statistics displayed correctly | Pass |
| 3 | View weekly report | Scroll to weekly report section | Weekly achievements listed | Report shows lessons, badges, improvements | Pass |
| 4 | Access child's achievements | Click "View Detailed Report" | Detailed progress report displayed | Detailed metrics and charts shown | Pass |
| 5 | Multiple children support | Parent linked to 2 children | Both children's progress displayed | Multiple child cards shown correctly | Pass |

### Functional Test 9: Admin Login and User Management

**Objective:** Verify admin can log in and manage users correctly.

**Table 5-21: Admin Operations Functional Test**

| No. | Test Case | Attribute & Value | Expected Result | Actual Result | Result |
|-----|-----------|-------------------|-----------------|---------------|--------|
| 1 | Admin login | Email: "admin@mutemate.com", Password: "admin123" | Redirect to admin dashboard | Admin dashboard displayed | Pass |
| 2 | View all users | Navigate to User Management | List of all users displayed | Users listed with roles and status | Pass |
| 3 | View user statistics | Check dashboard statistics | Total users, children, parents displayed | Statistics shown correctly | Pass |
| 4 | Access content management | Navigate to Lesson Management | Content management interface displayed | Management tools accessible | Pass |
| 5 | Wrong admin credentials | Email: "admin@mutemate.com", Password: "wrong" | Display error | "Invalid login credentials" shown | Pass |

## 5.3 Business Rules Testing

Decision table–based testing is used to validate complex business rules by organizing system inputs, conditions, and expected outputs in a structured tabular format. Since the MuteMate project includes several business rules such as badge eligibility criteria, reward claiming logic, shop purchase validation, currency balance checks, parent-child access control, and role-based permissions, decision tables provide a precise and systematic way to test these scenarios. Each decision table represents combinations of input conditions and the corresponding system actions, ensuring that all logical paths are covered and inconsistencies are identified early. This testing technique helps verify compliance with the Functional Requirements (FRs) and Use Cases by ensuring that every rule behaves correctly across all possible input combinations.

### Business Rule Set #1: Badge Eligibility Rules

- Badge eligibility is determined by user progress (quiz count, total points, total gems, perfect quiz achievements).
- Pending rewards are created when eligibility criteria are met.
- Users must claim rewards manually; rewards are not auto-awarded.

**Table 5-22: Badge Eligibility Decision Table**

| Condition | Rule 1 | Rule 2 | Rule 3 | Rule 4 | Rule 5 |
|-----------|--------|--------|--------|--------|--------|
| Quiz count >= requirement? | Y | N | — | — | — |
| Total points >= requirement? | — | — | Y | N | — |
| Total gems >= requirement? | — | — | — | — | Y |
| Has perfect quiz? | — | — | — | — | N |
| Expected Action | Create pending badge reward | No action | Create pending badge reward | No action | Create pending badge reward |
| Actual Action | Pending reward created | No reward created | Pending reward created | No reward created | Pending reward created |
| Result | Pass | Pass | Pass | Pass | Pass |

### Business Rule Set #2: Reward Claiming Rules

- Users can only claim pending rewards that belong to them.
- Claiming a reward updates user balances (points/gems) and awards the badge/milestone.
- Already claimed rewards cannot be claimed again.

**Table 5-23: Reward Claiming Decision Table**

| Condition | Rule 1 | Rule 2 | Rule 3 | Rule 4 |
|-----------|--------|--------|--------|--------|
| Reward exists? | Y | N | Y | Y |
| Reward belongs to user? | Y | — | Y | Y |
| Reward already claimed? | N | — | Y | N |
| User has sufficient validation? | Y | — | — | Y |
| Expected Action | Claim successful, balance updated | Show "Reward not found" | Show "Already claimed" | Claim successful |
| Actual Action | Reward claimed, balances updated | "Reward not found" shown | "Already claimed" shown | Reward claimed |
| Result | Pass | Pass | Pass | Pass |

### Business Rule Set #3: Shop Purchase Rules

- Users can purchase items with coins (points) or gems.
- Items already owned cannot be purchased again (returns success without charge).
- Free items are added to inventory without currency deduction.
- Purchase fails if insufficient currency.

**Table 5-24: Shop Purchase Decision Table**

| Condition | Rule 1 | Rule 2 | Rule 3 | Rule 4 | Rule 5 |
|-----------|--------|--------|--------|--------|--------|
| Item is free? | Y | N | N | N | N |
| Item already owned? | — | Y | N | N | N |
| Sufficient coins/gems? | — | — | Y | N | — |
| Payment method (coins/gems)? | — | — | Coins | Coins | Gems |
| Expected Action | Add to inventory (free) | Return success (owned) | Purchase successful | Show "Insufficient currency" | Show "Insufficient gems" |
| Actual Action | Item added free | Success returned | Purchase completed | "Insufficient coins" shown | "Insufficient gems" shown |
| Result | Pass | Pass | Pass | Pass | Pass |

### Business Rule Set #4: Username Uniqueness Rules

- Child usernames must be unique (case-insensitive).
- Parents must provide a valid child username for linking.
- Username must meet minimum length requirements (3+ characters).

**Table 5-25: Username Uniqueness Decision Table**

| Condition | Rule 1 | Rule 2 | Rule 3 | Rule 4 |
|-----------|--------|--------|--------|--------|
| Username length >= 3? | Y | N | Y | Y |
| Username available? | Y | — | N | N |
| Case-insensitive match exists? | — | — | N | Y |
| Expected Action | Accept username | Reject "Too short" | Reject "Username taken" | Reject "Username taken" |
| Actual Action | Username accepted | "Username must be at least 3 characters" | "Username already taken" | "Username already taken" |
| Result | Pass | Pass | Pass | Pass |

### Business Rule Set #5: Parent-Child Access Control Rules

- Parents can only view data for children they are linked to.
- Parents cannot view other children's data.
- Parents must provide valid child username during signup.

**Table 5-26: Parent-Child Access Control Decision Table**

| Condition | Rule 1 | Rule 2 | Rule 3 | Rule 4 |
|-----------|--------|--------|--------|--------|
| Parent linked to child? | Y | N | Y | Y |
| Child username exists? | Y | N | — | Y |
| Attempt to view child data? | Y | — | N | Y |
| Expected Action | Display child progress | Reject signup "Child not found" | No data shown | Display child progress |
| Actual Action | Child data displayed | "Child username not found" shown | Empty state shown | Child data displayed |
| Result | Pass | Pass | Pass | Pass |

### Business Rule Set #6: Role-Based Access Control Rules

- Children can only access their own data (profile, rewards, inventory).
- Parents can view linked children's data and their own profile.
- Admins have full system access (users, content, analytics).

**Table 5-27: Role-Based Access Control Decision Table**

| Condition | Rule 1 | Rule 2 | Rule 3 | Rule 4 |
|-----------|--------|--------|--------|--------|
| User role? | Child | Parent | Admin | Child |
| Attempt to view own data? | Y | Y | — | N |
| Attempt to view other's data? | N | N | — | Y |
| Expected Action | Access granted | Access granted | Full access | Access denied |
| Actual Action | Own data displayed | Own data displayed | All data accessible | "Unauthorized access" shown |
| Result | Pass | Pass | Pass | Pass |

### Business Rule Set #7: Currency Balance Validation Rules

- Purchases require sufficient currency balance.
- Balance cannot go negative.
- Zero balance allows viewing but not purchasing paid items.

**Table 5-28: Currency Balance Validation Decision Table**

| Condition | Rule 1 | Rule 2 | Rule 3 | Rule 4 |
|-----------|--------|--------|--------|--------|
| Balance >= price? | Y | N | Y | N |
| Balance = 0? | N | N | N | Y |
| Attempt purchase? | Y | Y | Y | Y |
| Expected Action | Purchase successful | Show "Insufficient currency" | Purchase successful | Show "Insufficient currency" |
| Actual Action | Purchase completed | "Insufficient coins/gems" shown | Purchase completed | "Insufficient coins/gems" shown |
| Result | Pass | Pass | Pass | Pass |

### Business Rule Set #8: Certificate Generation Rules

- Certificates are generated for achievements (badges, milestones, quiz completions).
- Certificate requires valid child name and date.
- Generated certificates can be shared via native platform sharing.

**Table 5-29: Certificate Generation Decision Table**

| Condition | Rule 1 | Rule 2 | Rule 3 | Rule 4 |
|-----------|--------|--------|--------|--------|
| Achievement earned? | Y | N | Y | Y |
| Child name provided? | Y | — | N | Y |
| Date provided? | Y | — | Y | Y |
| Expected Action | Generate certificate | No certificate | Reject "Name required" | Generate certificate |
| Actual Action | Certificate PNG generated | No certificate created | "Child name is required" shown | Certificate generated |
| Result | Pass | Pass | Pass | Pass |

## 5.4 Integration Testing

Integration testing ensures that individual modules of the MuteMate system work correctly when combined. While unit testing verifies isolated functions and functional testing validates feature-level behavior, integration testing focuses specifically on how modules interact, how data flows between components, and whether system interfaces function as expected.

For this project, integration testing was performed across key workflows that involve multiple components such as the Flutter frontend, Supabase backend APIs, PostgreSQL database, and internal service layers. The main goal was to verify that:

- Flutter UI correctly sends data to Supabase services
- Service layers communicate properly with Supabase PostgreSQL through RLS policies
- Reward system workflows execute end-to-end without errors
- Shop purchase flows integrate currency, inventory, and avatar systems correctly
- Certificate generation integrates with achievement system and sharing capabilities
- Parent-child relationship management works across authentication and data access layers

### Integration Testing 1: Child Signup ↔ Supabase Auth ↔ Database

**Testing Objective:** Verify signup flow: Flutter frontend sends data → Supabase Auth creates user → Database creates profile with username.

**Table 5-30: Child Sign-Up Flow Integration Test**

| No. | Test case | Attribute and value | Expected result | Actual result | Result |
|-----|-----------|---------------------|-----------------|---------------|--------|
| 1 | Submit signup form from frontend | {name:"Ali", username:"alikid123", password:"password123"} | Supabase Auth creates user, database creates profile with username, frontend shows dashboard | User created in auth, profile created in database, dashboard displayed | Pass |
| 2 | Signup with duplicate username | {username: already exists} | Frontend shows error, no user created | "Username already taken" shown, no user created | Pass |
| 3 | Database write failure during signup | Valid payload; database error | Frontend shows error, user not created in auth | Error displayed, no user or profile created | Pass |

### Integration Testing 2: Parent Signup ↔ Child Linking ↔ Database

**Testing Objective:** Verify parent signup validates child username, creates parent account, and establishes parent-child link in database.

**Table 5-31: Parent Sign-Up and Child Linking Integration Test**

| No. | Test case | Attribute and value | Expected result | Actual result | Result |
|-----|-----------|---------------------|-----------------|---------------|--------|
| 1 | Parent signup with valid child username | {name:"Ahmed", email:"ahmed@mail.com", password:"pass123", childUsername:"alikid123"} | Parent created, child username validated, parent-child link created in database | Parent account and link created successfully | Pass |
| 2 | Parent signup with invalid child username | {childUsername:"nonexistent"} | Frontend shows error, no parent created | "Child username not found" shown, signup prevented | Pass |
| 3 | Verify parent-child link in database | Query parent_child_links table | Link record exists with correct parent_id and child_id | Link record found in database | Pass |

### Integration Testing 3: Quiz Completion → Reward System → Badge Eligibility → Pending Rewards

**Testing Objective:** Verify complete reward workflow: quiz completion → points/gems awarded → badge eligibility checked → pending rewards created.

**Table 5-32: Quiz Completion to Reward System Integration Test**

| No. | Test case | Attribute and value | Expected result | Actual result | Result |
|-----|-----------|---------------------|-----------------|---------------|--------|
| 1 | Complete quiz with score | {userId:"user1", quizScore:80%, questionsAnswered:8/10} | Points and gems added to user_rewards, badge eligibility checked, pending rewards created if eligible | Rewards updated, eligibility checked, pending rewards created | Pass |
| 2 | Complete quiz triggering badge | {userId:"user1", quizCount reaches 5} | Badge eligibility met, pending reward created in pending_rewards table | Badge pending reward created successfully | Pass |
| 3 | Perfect quiz completion | {userId:"user1", quizScore:100%} | Perfect quiz badge eligibility triggered, pending reward created | Perfect quiz badge reward created | Pass |

### Integration Testing 4: Reward Claiming → Balance Update → Badge Award

**Testing Objective:** Validate reward claiming updates balances, awards badges, and creates transaction records.

**Table 5-33: Reward Claiming Integration Test**

| No. | Test case | Attribute and value | Expected result | Actual result | Result |
|-----|-----------|---------------------|-----------------|---------------|--------|
| 1 | Claim badge reward | {userId:"user1", rewardId:"badge1"} | Badge added to user_badges, points/gems added to user_rewards, transaction created, reward marked claimed | Badge awarded, balances updated, transaction recorded | Pass |
| 2 | Verify database updates | Query user_rewards, user_badges, reward_transactions | All tables updated correctly | Database records updated as expected | Pass |
| 3 | Claim reward with insufficient validation | {userId:"user1", rewardId:"badge2"} but reward belongs to different user | Access denied, no updates | "Unauthorized" error, database unchanged | Pass |

### Integration Testing 5: Shop Purchase → Currency Deduction → Inventory Update → Avatar Selection

**Testing Objective:** Ensure shop purchase flow integrates currency system, inventory management, and avatar availability.

**Table 5-34: Shop Purchase Integration Test**

| No. | Test case | Attribute and value | Expected result | Actual result | Result |
|-----|-----------|---------------------|-----------------|---------------|--------|
| 1 | Purchase character avatar with coins | {userId:"user1", itemId:"char1", priceCoins:100} | Coins deducted from user_rewards, item added to user_inventory, character available in selection | Purchase completed, balance updated, item in inventory | Pass |
| 2 | Purchase character avatar with gems | {userId:"user1", itemId:"char2", priceGems:50} | Gems deducted, item added to inventory | Purchase completed, gems updated, item available | Pass |
| 3 | Verify inventory update | Query user_inventory table | Item record exists with correct user_id and item_id | Inventory record found in database | Pass |
| 4 | Purchase with insufficient currency | {userId:"user1", itemId:"char1", priceCoins:200, userBalance:100} | Purchase rejected, balance unchanged | "Insufficient coins" shown, balance unchanged | Pass |

### Integration Testing 6: Free Avatar Customization → Save → Database Storage

**Testing Objective:** Verify avatar customization saves correctly to database and displays on dashboard.

**Table 5-35: Avatar Customization Integration Test**

| No. | Test case | Attribute and value | Expected result | Actual result | Result |
|-----|-----------|---------------------|-----------------|---------------|--------|
| 1 | Customize free avatar and save | {userId:"user1", customizationData:{hair:"curly", eyes:"blue"}} | Avatar data saved to user_avatars table, customization persisted | Avatar saved to database successfully | Pass |
| 2 | View customized avatar on dashboard | Navigate to dashboard | Customized avatar displayed from database | Avatar rendered correctly | Pass |
| 3 | Modify existing avatar | {userId:"user1", newCustomization:{hair:"straight"}} | Avatar updated in database | Avatar data updated successfully | Pass |

### Integration Testing 7: Certificate Generation → Image Processing → Sharing

**Testing Objective:** Validate certificate generation creates image, stores reference, and enables sharing.

**Table 5-36: Certificate Generation Integration Test**

| No. | Test case | Attribute and value | Expected result | Actual result | Result |
|-----|-----------|---------------------|-----------------|---------------|--------|
| 1 | Generate certificate for achievement | {userId:"user1", achievementId:"badge1", childName:"Ali", date:"Jan 15, 2024"} | Certificate PNG generated, certificate record created in certificates table | Certificate generated and saved successfully | Pass |
| 2 | Verify certificate in database | Query certificates table | Certificate record exists with user_id and achievement_id | Certificate record found | Pass |
| 3 | Share certificate via native share | Click share button | Native platform share sheet displayed | Share options shown correctly | Pass |

### Integration Testing 8: Parent Dashboard → Load Child Data → Display Progress

**Testing Objective:** Verify parent dashboard loads child data correctly through parent-child relationship.

**Table 5-37: Parent Dashboard Integration Test**

| No. | Test case | Attribute and value | Expected result | Actual result | Result |
|-----|-----------|---------------------|-----------------|---------------|--------|
| 1 | Parent login and load dashboard | {parentId:"parent1"} | Child data loaded via parent_child_links, progress displayed | Child avatar, stats, and progress shown correctly | Pass |
| 2 | Verify child data query | Query parent_child_links and users tables | Child profile retrieved correctly | Child data retrieved successfully | Pass |
| 3 | Parent with no linked child | {parentId:"parent2", noChildren:true} | Empty state displayed | "No child linked" message shown | Pass |
| 4 | Multiple children support | {parentId:"parent1", children:2} | All children's data displayed | Multiple child cards shown correctly | Pass |

### Integration Testing 9: Authentication Flow → Role-Based Routing

**Testing Objective:** Validate authentication determines user role and routes to correct dashboard.

**Table 5-38: Authentication and Routing Integration Test**

| No. | Test case | Attribute and value | Expected result | Actual result | Result |
|-----|-----------|---------------------|-----------------|---------------|--------|
| 1 | Child login with username | {username:"alikid123", password:"pass123"} | Authenticated as child, redirected to child dashboard | Child dashboard displayed | Pass |
| 2 | Parent login with email | {email:"ahmed@mail.com", password:"pass123"} | Authenticated as parent, redirected to parent dashboard | Parent dashboard displayed | Pass |
| 3 | Admin login | {email:"admin@mutemate.com", password:"admin123"} | Authenticated as admin, redirected to admin dashboard | Admin dashboard displayed | Pass |
| 4 | Invalid credentials | {username:"alikid123", password:"wrong"} | Authentication failed, stays on login | "Invalid login credentials" shown | Pass |

### Integration Testing 10: Database Transaction Integrity

**Testing Objective:** Verify database transactions maintain consistency across related operations.

**Table 5-39: Database Transaction Integrity Integration Test**

| No. | Test case | Attribute and value | Expected result | Actual result | Result |
|-----|-----------|---------------------|-----------------|---------------|--------|
| 1 | Shop purchase transaction | Purchase item requiring multiple table updates | All updates succeed or all fail (atomicity) | Transaction completed atomically | Pass |
| 2 | Reward claiming transaction | Claim reward updating multiple tables | All balance and badge updates succeed together | Transaction completed successfully | Pass |
| 3 | Partial failure handling | Simulate database error during transaction | Transaction rolled back, no partial updates | Rollback successful, database consistent | Pass |

### Integration Testing 11: RLS Policy Enforcement

**Testing Objective:** Validate Row Level Security policies restrict data access correctly.

**Table 5-40: RLS Policy Enforcement Integration Test**

| No. | Test case | Attribute and value | Expected result | Actual result | Result |
|-----|-----------|---------------------|-----------------|---------------|--------|
| 1 | Child accessing own data | {userId:"user1", queryOwnRewards:true} | Data returned successfully | Own rewards displayed | Pass |
| 2 | Child accessing other's data | {userId:"user1", queryOtherUserRewards:"user2"} | Access denied by RLS | "Permission denied" error | Pass |
| 3 | Parent accessing linked child | {parentId:"parent1", childId:"child1", linked:true} | Child data returned | Child progress displayed | Pass |
| 4 | Parent accessing unlinked child | {parentId:"parent1", childId:"child2", linked:false} | Access denied by RLS | "Permission denied" error | Pass |
| 5 | Admin accessing all data | {adminId:"admin1", queryAllUsers:true} | All user data returned | User management data displayed | Pass |

---

## Conclusion

This chapter presented comprehensive testing and evaluation activities performed on the MuteMate system, covering unit testing of individual components, functional testing of end-to-end workflows, business rules testing using decision tables, and integration testing of cross-module interactions. The testing process validated that all core functionalities including user authentication, quiz completion, reward claiming, shop purchases, avatar customization, certificate generation, and parent-child relationship management operate correctly and meet the specified requirements.

All test cases were executed successfully, confirming that the system is stable, secure, and ready for deployment. The comprehensive testing approach ensured that both valid and invalid scenarios are handled appropriately, user data is protected through role-based access control, and all business rules are enforced correctly throughout the application.

---

**End of Chapter 5: Testing and Evaluation**



