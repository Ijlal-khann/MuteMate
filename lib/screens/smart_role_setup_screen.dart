import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/screens/login_screen.dart';
import 'package:mutemate/screens/sign_up_screen.dart';
import 'package:flutter_animate/flutter_animate.dart';

class SmartRoleSetupScreen extends StatefulWidget {
  static const String routeName = '/smart-role-setup';
  const SmartRoleSetupScreen({super.key});

  @override
  State<SmartRoleSetupScreen> createState() => _SmartRoleSetupScreenState();
}

class _SmartRoleSetupScreenState extends State<SmartRoleSetupScreen> {
  static const Color _navy = Color(0xFF1E3A8A);
  static const Color _navyLight = Color(0xFFEFF6FF);

  String? _selectedRole;

  final Map<String, RoleInfo> _roles = {
    'child': RoleInfo(
      title: 'I\'m a Learner',
      subtitle: 'Learn sign language through interactive lessons and games',
      icon: Icons.child_care_rounded,
      features: ['3D Animated Lessons', 'Interactive Games', 'Progress Tracking', 'Rewards & Badges'],
    ),
    'parent': RoleInfo(
      title: 'I\'m a Parent',
      subtitle: 'Monitor your child\'s progress and learn together',
      icon: Icons.family_restroom_rounded,
      features: ['Track Child Progress', 'View Detailed Reports', 'Learn Sign Language', 'AI Assistant Support'],
    ),
  };

  void _selectRole(String role) => setState(() => _selectedRole = role);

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
    Navigator.pushNamed(context, SignUpScreen.routeName, arguments: _selectedRole);
  }

  void _goToLogin() => Navigator.pushReplacementNamed(context, LoginScreen.routeName);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Navy header strip
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(8, 8, 24, 20),
              decoration: const BoxDecoration(
                color: _navy,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(28),
                  bottomRight: Radius.circular(28),
                ),
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 4),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Create Account',
                        style: GoogleFonts.nunito(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                        ),
                      ),
                      Text(
                        'Choose your role to get started',
                        style: GoogleFonts.nunito(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.1, end: 0),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 8),
                    Text(
                      'Who are you?',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.nunito(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF1E293B),
                      ),
                    ).animate().fadeIn(duration: 400.ms, delay: 100.ms).slideY(begin: 0.1, end: 0),
                    const SizedBox(height: 6),
                    Text(
                      'Select your role to continue',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.nunito(
                        fontSize: 15,
                        color: const Color(0xFF64748B),
                      ),
                    ).animate().fadeIn(duration: 400.ms, delay: 150.ms),
                    const SizedBox(height: 32),
                    ..._roles.entries.toList().asMap().entries.map((entry) {
                      final idx = entry.key;
                      final roleKey = entry.value.key;
                      final roleInfo = entry.value.value;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: _buildRoleCard(roleKey, roleInfo)
                            .animate()
                            .fadeIn(duration: 400.ms, delay: (200 + idx * 100).ms)
                            .slideY(begin: 0.1, end: 0, delay: (200 + idx * 100).ms),
                      );
                    }),
                    const SizedBox(height: 24),
                    SizedBox(
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _continue,
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              _selectedRole != null ? _navy : const Color(0xFFCBD5E1),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: _selectedRole != null ? 2 : 0,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                        ),
                        child: Text(
                          'Continue',
                          style: GoogleFonts.nunito(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ).animate().fadeIn(duration: 400.ms, delay: 400.ms),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Already have an account? ',
                          style: GoogleFonts.nunito(
                            color: const Color(0xFF64748B),
                            fontSize: 14,
                          ),
                        ),
                        TextButton(
                          onPressed: _goToLogin,
                          style: TextButton.styleFrom(
                            foregroundColor: _navy,
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          ),
                          child: Text(
                            'Sign In',
                            style: GoogleFonts.nunito(
                              color: _navy,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ).animate().fadeIn(duration: 400.ms, delay: 500.ms),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoleCard(String roleKey, RoleInfo roleInfo) {
    final bool isSelected = _selectedRole == roleKey;
    return GestureDetector(
      onTap: () => _selectRole(roleKey),
      child: Stack(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
            decoration: BoxDecoration(
              color: isSelected ? _navyLight : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isSelected ? const Color(0xFFBFDBFE) : const Color(0xFFE2E8F0),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isSelected ? 0.08 : 0.04),
                  blurRadius: isSelected ? 16 : 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFFDBEAFE) : _navyLight,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(roleInfo.icon, size: 28, color: _navy),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        roleInfo.title,
                        style: GoogleFonts.nunito(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        roleInfo.subtitle,
                        style: GoogleFonts.nunito(
                          fontSize: 13,
                          color: const Color(0xFF64748B),
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSelected ? _navy : Colors.transparent,
                    border: Border.all(
                      color: isSelected ? _navy : const Color(0xFFCBD5E1),
                      width: 2,
                    ),
                  ),
                  child: isSelected
                      ? const Icon(Icons.check, color: Colors.white, size: 14)
                      : null,
                ),
              ],
            ),
          ),
          // Left accent strip using Positioned — avoids non-uniform border issue
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 4,
              decoration: BoxDecoration(
                color: isSelected ? _navy : Colors.transparent,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  bottomLeft: Radius.circular(20),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class RoleInfo {
  final String title;
  final String subtitle;
  final IconData icon;
  final List<String> features;

  RoleInfo({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.features,
  });
}
