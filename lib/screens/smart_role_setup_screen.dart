import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/screens/login_screen.dart';
import 'package:mutemate/screens/sign_up_screen.dart';
import 'package:mutemate/utils/responsive_helper.dart';

class SmartRoleSetupScreen extends StatefulWidget {
  static const String routeName = '/smart-role-setup';
  const SmartRoleSetupScreen({super.key});

  @override
  State<SmartRoleSetupScreen> createState() => _SmartRoleSetupScreenState();
}

class _SmartRoleSetupScreenState extends State<SmartRoleSetupScreen> {
  String? _selectedRole;
  final Map<String, RoleInfo> _roles = {
    'child': RoleInfo(
      title: 'I\'m a Learner',
      subtitle: 'Learn sign language through interactive lessons and games',
      icon: Icons.child_care_rounded,
      color: const Color(0xFF64B5F6),
      features: [
        '3D Animated Lessons',
        'Interactive Games',
        'Progress Tracking',
        'Rewards & Badges',
      ],
    ),
    'parent': RoleInfo(
      title: 'I\'m a Parent',
      subtitle: 'Monitor your child\'s progress and learn together',
      icon: Icons.family_restroom_rounded,
      color: Colors.indigo.shade400,
      features: [
        'Track Child Progress',
        'View Detailed Reports',
        'Learn Sign Language',
        'AI Assistant Support',
      ],
    ),
    'admin': RoleInfo(
      title: 'I\'m an Administrator',
      subtitle: 'Manage content, users, and system settings',
      icon: Icons.admin_panel_settings_rounded,
      color: Colors.grey.shade700,
      features: [
        'User Management',
        'Content Management',
        'System Settings',
        'Analytics & Reports',
      ],
    ),
  };

  void _selectRole(String role) {
    setState(() {
      _selectedRole = role;
    });
  }

  void _continue() {
    if (_selectedRole == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a role to continue'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Navigate to sign up with the selected role (allow back navigation)
    Navigator.pushNamed(
      context,
      SignUpScreen.routeName,
      arguments: _selectedRole,
    );
  }

  void _goToLogin() {
    Navigator.pushReplacementNamed(context, LoginScreen.routeName);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF424242)),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: ResponsiveHelper.responsivePadding(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 20),
                // Header
                Text(
                  'Who are you?',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.nunito(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF424242),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Select your role to get started',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.nunito(
                    fontSize: 16,
                    color: Colors.grey[700],
                  ),
                ),
                const SizedBox(height: 40),
                // Role cards
                ..._roles.entries.map((entry) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16.0),
                    child: _buildRoleCard(entry.key, entry.value),
                  );
                }),
                const SizedBox(height: 32),
                // Continue button
                SizedBox(
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _continue,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _selectedRole != null
                          ? _roles[_selectedRole!]!.color
                          : Colors.grey[400],
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 4,
                    ),
                    child: Text(
                      'Continue',
                      style: GoogleFonts.nunito(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Login link
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Already have an account? ',
                      style: GoogleFonts.nunito(
                        color: Colors.grey[700],
                      ),
                    ),
                    TextButton(
                      onPressed: _goToLogin,
                      child: Text(
                        'Sign In',
                        style: GoogleFonts.nunito(
                          color: _roles['child']!.color,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRoleCard(String roleKey, RoleInfo roleInfo) {
    final bool isSelected = _selectedRole == roleKey;

    return InkWell(
      onTap: () => _selectRole(roleKey),
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: ResponsiveHelper.responsivePadding(context),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? roleInfo.color : Colors.grey[300]!,
            width: isSelected ? 3 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: roleInfo.color.withOpacity(0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Row(
          children: [
            // Icon
            Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                color: roleInfo.color.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(
                roleInfo.icon,
                size: 36,
                color: roleInfo.color,
              ),
            ),
            const SizedBox(width: 20),
            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    roleInfo.title,
                    style: GoogleFonts.nunito(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF424242),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    roleInfo.subtitle,
                    style: GoogleFonts.nunito(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Features
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: roleInfo.features.take(2).map((feature) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: roleInfo.color.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          feature,
                          style: GoogleFonts.nunito(
                            fontSize: 11,
                            color: roleInfo.color,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            // Selection indicator
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? roleInfo.color : Colors.transparent,
                border: Border.all(
                  color: isSelected ? roleInfo.color : Colors.grey[400]!,
                  width: 2,
                ),
              ),
              child: isSelected
                  ? const Icon(
                      Icons.check,
                      color: Colors.white,
                      size: 16,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

class RoleInfo {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final List<String> features;

  RoleInfo({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.features,
  });
}

