# Update Login Screen UI

The goal is to update the `LoginScreen` to implement role-specific theming and fix visibility issues with the role selector.

## Proposed Changes

### `lib/screens/login_screen.dart`

1.  **Define Role Theme Data:**
    - Create a centralized way to get theme colors based on `_role`.
    - **Kid**: Primary Red (`0xFFFF6B6B`), Background Gradient (Red/Warm tones).
    - **Parent**: Primary Blue (`0xFF42A5F5`), Background Gradient (Blue tones).
    - **Admin**: Primary Gold (`0xFFFFD700`), Background Gradient (Gold/Dark tones).

2.  **Update `build` method:**
    - Use the new theme colors for `primaryButtonColor`, `backgroundColor`, and `gradientColors`.
    - Ensure `gradientColors` are drastically different per role as requested ("whole background button widgets should be red... blue texture... golden texture").

3.  **Update Role Selector (`_buildRoleButton`):**
    - Fix the visibility issue: Unselected items currently might be blending in.
    - Ensure unselected items have a visible icon and text color (e.g., `Colors.grey[600]` or similar contrast color).
    - Apply the requested "red/blue/gold" theme to the *selected* state and potentially the container background if needed, but primarily the active elements.

4.  **Update Button & Input Fields:**
    - Ensure the "Sign in" button uses the role-specific primary color.
    - Update `_buildTextFormField` to use the role color for focus borders and icons.

## Implementation Details

- **Kid Theme**:
    - Primary: `Color(0xFFFF6B6B)` (Red)
    - Gradient: `[Color(0xFFFFEBEE), Color(0xFFFFCDD2)]` (Light Red)
- **Parent Theme**:
    - Primary: `Color(0xFF42A5F5)` (Blue)
    - Gradient: `[Color(0xFFE3F2FD), Color(0xFFBBDEFB)]` (Light Blue)
- **Admin Theme**:
    - Primary: `Color(0xFFFFD700)` (Gold) - *Note: Gold text on white can be hard to read, might need a darker gold/amber for text/icons like `Color(0xFFFFA000)` or `Color(0xFFFBC02D)`.*
    - Gradient: `[Color(0xFFFFF8E1), Color(0xFFFFECB3)]` (Light Amber)

- **Role Selector Fix**:
    - Ensure `_buildRoleButton` uses a distinct color for unselected state icons/text that contrasts with the white background of the selector container.

