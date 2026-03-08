# Kid-Friendly Reward Claiming System 🎮✨

## Overview

This document describes the implementation of the RPG-style reward claiming system for the MuteMate application. The system allows children to manually claim rewards (points, gems, badges, milestones) they've earned, making the experience more engaging and interactive.

## Key Features

### 1. **Manual Reward Claiming** 🎁
- Rewards are no longer automatically applied
- Users must tap on rewards to claim them
- Creates an engaging, game-like experience similar to RPG games

### 2. **Visual Feedback** 🌟
- **Claimable Items**: Shimmer effect, glowing borders, pulsing animation
- **Claimed Items**: Faded appearance with green checkmark
- **Locked Items**: Greyed out with lock icon and progress bar

### 3. **Celebration Animations** 🎉
- Lottie star explosion when claiming rewards
- Confetti falling from the top
- Animated points/gems counter
- Success snackbar with motivational message

### 4. **Context-Aware Navigation** 🧭
- Notification shows all unclaimed rewards
- Tapping on a reward navigates to its specific screen
  - Badge rewards → Badges Screen
  - Milestone rewards → Milestones Screen
  - Quiz rewards → Quiz Screen

### 5. **Persistent Notification** 🔔
- Shows on dashboard when rewards are available
- Updates in real-time as rewards are claimed
- Simple, child-friendly message: "🎁 You have unclaimed rewards!"

## Architecture

### Database Schema

**Table: `pending_rewards`**
```sql
- id (UUID, Primary Key)
- user_id (UUID, Foreign Key)
- reward_type (TEXT) -- 'badge', 'milestone', 'quiz_completion', etc.
- reward_source_id (UUID) -- ID of the badge, milestone, etc.
- reward_name (TEXT)
- reward_description (TEXT)
- points_reward (INTEGER)
- gems_reward (INTEGER)
- is_claimed (BOOLEAN)
- claimed_at (TIMESTAMPTZ)
- created_at (TIMESTAMPTZ)
- updated_at (TIMESTAMPTZ)
```

### New Files Created

#### 1. **Animation Utilities**
- `lib/utils/animation_presets.dart`
  - Reusable animation configurations
  - Shimmer color presets (gold, silver, bronze, etc.)
  - Bouncy scale, pulsing glow, wiggle, slide-in animations

#### 2. **Widgets**
- `lib/widgets/claim_celebration.dart`
  - Full-screen celebration overlay
  - Lottie animations + confetti
  - Animated points/gems counter

- `lib/widgets/progress_dialog.dart`
  - Shows progress for locked badges/milestones
  - Animated progress bar
  - Motivational messages

- `lib/widgets/pending_rewards_list.dart`
  - Bottom sheet showing all pending rewards
  - Grouped by reward type
  - Tap to navigate to specific screen

- `lib/widgets/claimable_badge_card.dart`
  - Badge card with three states (locked, claimable, claimed)
  - Shimmer effect for claimable badges
  - Progress indicator for locked badges

- `lib/widgets/milestone_card.dart`
  - Similar to badge card but with horizontal layout
  - Progress bar for incomplete milestones
  - Tap to claim or view progress

#### 3. **Screens**
- `lib/screens/milestones_screen.dart`
  - Displays all milestones
  - "Claim All" button for multiple milestones
  - Visual states for locked/claimable/claimed

#### 4. **Updated Files**
- `lib/screens/badges_screen.dart`
  - Added instant claim functionality
  - Shimmer effects for claimable badges
  - "Claim All Badges" button
  - Progress dialog for locked badges

- `lib/screens/dashboard_screen.dart`
  - Persistent notification banner
  - Tap to show pending rewards bottom sheet
  - Real-time update of pending rewards count

- `lib/services/reward_service.dart`
  - `getPendingRewardsByType()` - Group rewards by type
  - `claimRewardInstantly()` - One-tap claim with celebration
  - `getRewardNavigationTarget()` - Determine navigation route

## Animation Libraries Used

### 1. **Lottie** (`lottie: ^3.0.0`)
- Professional celebration animations
- Star explosions, trophies, sparkles
- Loaded from network or local assets

### 2. **Shimmer** (`shimmer: ^3.0.0`)
- Magical glowing effect for claimable items
- Multiple color presets
- Smooth, continuous animation

### 3. **Flutter Animate** (`flutter_animate: ^4.5.0`)
- Bouncy, playful animations
- Pulsing, scaling, sliding effects
- Easy to chain multiple animations

### 4. **Confetti** (already in project)
- Particle celebration effects
- Explosive confetti burst
- Colorful and engaging for children

## User Flow

### Completing a Quiz
1. User completes quiz
2. System creates **pending reward** (not yet claimed)
3. System checks for badge/milestone eligibility
4. Creates pending rewards for any earned badges/milestones
5. User returns to dashboard

### Claiming Rewards
1. Dashboard shows notification: "🎁 You have unclaimed rewards!"
2. User taps notification
3. Bottom sheet appears with list of pending rewards
4. User taps a reward item (e.g., "First Quiz Badge")
5. Navigation to Badges Screen
6. Badge glows with shimmer effect
7. User taps the glowing badge
8. **Celebration animation plays** (stars + confetti)
9. Points are added to user's total
10. Badge shows checkmark, fades slightly
11. Notification count updates

### Checking Progress (Locked Items)
1. User taps on a locked badge
2. Progress dialog appears
3. Shows current progress (e.g., "3 / 10 quizzes")
4. Progress bar with percentage
5. Motivational message: "Keep going! You can do it!"

## Visual States

### Claimable State ✨
- **Border**: 3px solid, color matches reward type
- **Background**: Gradient (light version of color)
- **Animation**: Shimmer effect, pulsing scale (1.0 → 1.05 → 1.0)
- **Badge**: Red "NEW" label in top-right
- **Hint**: "👆 Tap to claim!" text at bottom
- **Shadow**: Glowing shadow effect

### Claimed State ✅
- **Border**: 2px solid grey
- **Background**: Light grey
- **Icon**: Green checkmark overlay
- **Opacity**: 0.7 (slightly faded)
- **Animation**: None

### Locked State 🔒
- **Border**: 2px solid light grey
- **Background**: Very light grey
- **Icon**: Lock icon overlay
- **Opacity**: 0.5 (faded)
- **Progress**: Progress bar showing completion percentage
- **Text**: Shows "X / Y completed"
- **Tap**: Opens progress dialog

## Color Scheme

### Badges
- **Primary**: Blue (`Colors.blue`)
- **Claimable**: Amber shimmer
- **Glow**: Amber with 50% opacity

### Milestones
- **Primary**: Green (`Colors.green`)
- **Claimable**: Green shimmer
- **Glow**: Green with 50% opacity

### Rewards
- **Points**: Amber/Gold (`Colors.amber`)
- **Gems**: Blue (`Colors.blue`)

## Performance Considerations

1. **Lottie Animations**: Loaded from network with fallback to icon
2. **Shimmer Effect**: Uses efficient painter, minimal overhead
3. **Confetti**: Auto-disposes after 2 seconds
4. **Real-time Updates**: Uses streams for reactive UI
5. **Asset Loading**: Lazy loading for animations

## Database Seed Data

The system includes seed data for 10 badges and 6 milestones:

### Badges
1. **First Steps** - Complete your first quiz (50 pts)
2. **Perfect Score** - Get 100% accuracy (100 pts)
3. **Quiz Master** - Complete 5 quizzes (150 pts)
4. **Sign Champion** - Complete 10 quizzes (200 pts)
5. **Early Bird** - Complete quiz before 9 AM (75 pts)
6. **Weekend Warrior** - Complete quiz on weekend (80 pts)
7. **Speed Demon** - Complete quiz under 2 minutes (120 pts)
8. **Consistent Learner** - Complete quizzes 3 days in a row (180 pts)
9. **Point Collector** - Earn 500 total points (250 pts)
10. **Sign Master** - Complete 20 quizzes (500 pts)

### Milestones
1. **Beginner's Journey** - Complete 5 quizzes (100 pts, 10 gems)
2. **Rising Star** - Complete 10 quizzes (200 pts, 20 gems)
3. **Quiz Pro** - Complete 20 quizzes (400 pts, 40 gems)
4. **Point Master** - Earn 500 points (300 pts, 50 gems)
5. **Badge Collector** - Earn 5 badges (250 pts, 30 gems)
6. **Expert Level** - Earn 1000 points (500 pts, 100 gems)

## Testing Checklist

- [ ] Complete a quiz → Creates pending reward
- [ ] Dashboard shows notification with correct count
- [ ] Tap notification → Bottom sheet appears
- [ ] Bottom sheet shows all pending rewards
- [ ] Tap badge reward → Navigates to Badges Screen
- [ ] Badge glows with shimmer effect
- [ ] Tap badge → Celebration animation plays
- [ ] Points update correctly
- [ ] Badge shows checkmark
- [ ] Notification count decreases
- [ ] Tap locked badge → Progress dialog appears
- [ ] Progress bar shows correct percentage
- [ ] "Claim All" button works for multiple rewards
- [ ] Milestone claiming works similarly to badges

## Future Enhancements

1. **Sound Effects** - Add audio feedback for claims
2. **Custom Avatar Reactions** - Show avatar celebrating
3. **Daily Login Rewards** - Reward daily app usage
4. **Streak System** - Track consecutive days of learning
5. **Achievement Chains** - Link related achievements
6. **Leaderboards** - Show top reward earners
7. **Gift Rewards** - Allow parents to gift rewards
8. **Seasonal Events** - Special rewards for holidays

## Troubleshooting

### Rewards not showing as claimable
- Check `pending_rewards` table in database
- Verify `is_claimed` is `false`
- Ensure `reward_source_id` matches badge/milestone ID

### Shimmer not visible
- Check device performance settings
- Verify shimmer package is installed
- Check color contrast

### Celebration animation not playing
- Check network connection (for Lottie)
- Verify confetti controller is initialized
- Check for console errors

### Navigation not working
- Verify routes are registered in `main.dart`
- Check route names match exactly
- Ensure screens are imported

## Credits

**Animation Libraries:**
- [Lottie](https://pub.dev/packages/lottie) - Airbnb
- [Shimmer](https://pub.dev/packages/shimmer) - Hung Duy Ha
- [Flutter Animate](https://pub.dev/packages/flutter_animate) - gskinner
- [Confetti](https://pub.dev/packages/confetti) - Amir Hossein Yousefpur

**Design Inspiration:**
- RPG game reward systems
- Pokemon achievement system
- Mobile game daily rewards

---

**Implementation Date**: November 2025
**Version**: 1.0.0
**Developer**: AI Assistant















