import 'package:flutter/material.dart';
import 'package:mutemate/screens/admin_dashboard_screen.dart';
import 'package:mutemate/screens/face_enrollment_screen.dart';
import 'package:mutemate/screens/forgot_password_screen.dart';
import 'package:mutemate/screens/sign_up_screen.dart';
import 'package:mutemate/screens/parent_dashboard_screen.dart';
import 'package:mutemate/services/auth_service.dart';
import 'package:mutemate/models/user_model.dart';
import 'package:mutemate/utils/responsive_helper.dart';
import 'package:mutemate/widgets/animated_button.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';

class LoginScreen extends StatefulWidget {
  static const String routeName = '/login';
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const Color _navyLight = Color(0xFFEFF6FF);

  // Role-based accent colors
  static const Color _childColor  = Color(0xFFFF6B6B);
  static const Color _parentColor = Color(0xFF42A5F5);
  static const Color _adminColor  = Color(0xFF009688);

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _obscure = true;
  String _role = 'child';

  Color get _roleColor => _role == 'parent'
      ? _parentColor
      : (_role == 'admin' ? _adminColor : _childColor);

  @override
  void dispose() {
    _emailController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    final result = await AuthService.signIn(
      email: _role == 'child' ? '' : _emailController.text.trim(),
      password: _passwordController.text,
      username: _role == 'child' ? _usernameController.text.trim() : null,
    );

    if (mounted) Navigator.of(context).pop();

    if (mounted) {
      if (result['success'] == true) {
        final userProfile = result['userProfile'] as UserModel?;
        final userRole = userProfile?.role ?? _role;

        if (userRole == 'parent') {
          Navigator.pushReplacementNamed(context, ParentDashboardScreen.routeName);
        } else if (userRole == 'admin') {
          Navigator.pushReplacementNamed(context, AdminDashboardScreen.routeName);
        } else {
          Navigator.pushReplacementNamed(
            context,
            FaceEnrollmentScreen.routeName,
            arguments: <String, String>{'role': userRole},
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] as String),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isAdmin = _role == 'admin';
    final bool isKid = _role == 'child';
    final Color roleColor = _roleColor;

    final String subtitleText = isAdmin
        ? 'Administrator Access'
        : (_role == 'parent'
            ? 'Track and manage your child\'s progress'
            : 'Learn sign language the fun way!');

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: ResponsiveHelper.isMobile(context)
                    ? double.infinity
                    : ResponsiveHelper.isTablet(context)
                        ? 500
                        : 600,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Role-colored header
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(24, 40, 24, 32),
                    decoration: BoxDecoration(
                      color: roleColor,
                      borderRadius: const BorderRadius.only(
                        bottomLeft: Radius.circular(32),
                        bottomRight: Radius.circular(32),
                      ),
                    ),
                    child: Column(
                      children: [
                          Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.2),
                                  blurRadius: 16,
                                  spreadRadius: 2,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: Image.asset(
                                'assets/logo.png',
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Icon(
                                  isAdmin
                                      ? Icons.admin_panel_settings_rounded
                                      : (_role == 'parent'
                                          ? Icons.family_restroom
                                          : Icons.handshake_rounded),
                                  size: 42,
                                  color: roleColor,
                                ),
                              ),
                            ),
                          )
                            .animate()
                            .scale(
                              begin: const Offset(0.6, 0.6),
                              end: const Offset(1, 1),
                              duration: isKid ? 600.ms : 400.ms,
                              curve: isKid ? Curves.elasticOut : Curves.easeOut,
                            )
                            .fadeIn(duration: 400.ms),
                        const SizedBox(height: 14),
                        Text(
                          'MuteMate',
                          style: GoogleFonts.nunito(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 26,
                            letterSpacing: 0.5,
                          ),
                        )
                            .animate()
                            .fadeIn(duration: 400.ms, delay: 150.ms)
                            .slideY(begin: -0.1, end: 0, delay: 150.ms),
                        const SizedBox(height: 4),
                        Text(
                          subtitleText,
                          style: GoogleFonts.nunito(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 14,
                          ),
                          textAlign: TextAlign.center,
                        )
                            .animate()
                            .fadeIn(duration: 400.ms, delay: 200.ms),
                      ],
                    ),
                  ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.05, end: 0),

                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Role selector
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              _buildRoleTab('Kid', 'child', Icons.child_care, _childColor, 0),
                              _buildRoleTab('Parent', 'parent', Icons.family_restroom, _parentColor, 1),
                              _buildRoleTab('Admin', 'admin', Icons.admin_panel_settings, _adminColor, 2),
                            ],
                          ),
                        )
                            .animate()
                            .fadeIn(duration: 400.ms, delay: 200.ms)
                            .slideY(begin: 0.1, end: 0, delay: 200.ms),
                        const SizedBox(height: 24),

                        // Form card
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 20,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (_role == 'child')
                                  _buildField(
                                    controller: _usernameController,
                                    label: 'Username',
                                    icon: Icons.alternate_email,
                                    accentColor: roleColor,
                                    keyboardType: TextInputType.text,
                                    validator: (v) {
                                      if (v == null || v.trim().isEmpty) return 'Username is required';
                                      if (v.trim().length < 3) return 'At least 3 characters';
                                      return null;
                                    },
                                  )
                                else
                                  _buildField(
                                    controller: _emailController,
                                    label: 'Email',
                                    icon: Icons.email_outlined,
                                    accentColor: roleColor,
                                    keyboardType: TextInputType.emailAddress,
                                    validator: (v) {
                                      if (v == null || v.trim().isEmpty) return 'Email is required';
                                      if (!RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$')
                                          .hasMatch(v.trim())) return 'Enter a valid email';
                                      return null;
                                    },
                                  ),
                                const SizedBox(height: 16),
                                _buildField(
                                  controller: _passwordController,
                                  label: 'Password',
                                  icon: Icons.lock_outline,
                                  accentColor: roleColor,
                                  obscureText: _obscure,
                                  validator: (v) {
                                    if (v == null || v.isEmpty) return 'Password is required';
                                    return null;
                                  },
                                  suffixIcon: IconButton(
                                    onPressed: () => setState(() => _obscure = !_obscure),
                                    icon: Icon(
                                      _obscure
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                      color: Colors.grey[500],
                                      size: 20,
                                    ),
                                  ),
                                ),
                                if (!isAdmin) ...[
                                  const SizedBox(height: 4),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton(
                                      onPressed: () => Navigator.pushNamed(
                                          context, ForgotPasswordScreen.routeName),
                                      style: TextButton.styleFrom(
                                        foregroundColor: roleColor,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 4),
                                      ),
                                      child: Text(
                                        'Forgot password?',
                                        style: GoogleFonts.nunito(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 16),
                                AnimatedButton(
                                  isPlayful: isKid,
                                  onPressed: _submit,
                                  backgroundColor: roleColor,
                                  foregroundColor: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 14, horizontal: 24),
                                  child: Text(
                                    'Sign in',
                                    style: GoogleFonts.nunito(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                            .animate()
                            .fadeIn(duration: 400.ms, delay: 350.ms)
                            .slideY(begin: 0.1, end: 0, delay: 350.ms),

                        if (!isAdmin) ...[
                          const SizedBox(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _role == 'child' ? 'New here? ' : 'No account? ',
                                style: GoogleFonts.nunito(
                                  color: const Color(0xFF64748B),
                                  fontSize: 14,
                                ),
                              ),
                              TextButton(
                                onPressed: () => Navigator.pushNamed(
                                    context, SignUpScreen.routeName,
                                    arguments: _role),
                                style: TextButton.styleFrom(
                                  foregroundColor: roleColor,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                ),
                                child: Text(
                                  _role == 'child' ? 'Create an account' : 'Sign up',
                                  style: GoogleFonts.nunito(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ).animate().fadeIn(duration: 400.ms, delay: 500.ms),
                        ],
                        SizedBox(height: MediaQuery.of(context).padding.bottom + 24),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRoleTab(String label, String roleValue, IconData icon, Color tabColor, int idx) {
    final bool isSelected = _role == roleValue;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _role = roleValue),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: isSelected ? tabColor : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: tabColor.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 20,
                color: isSelected ? Colors.white : const Color(0xFF94A3B8),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: GoogleFonts.nunito(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected ? Colors.white : const Color(0xFF94A3B8),
                ),
              ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(duration: 300.ms, delay: (idx * 50).ms);
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required Color accentColor,
    bool obscureText = false,
    Widget? suffixIcon,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
  }) {
    final Color fillColor = Color.lerp(accentColor, Colors.white, 0.93) ?? const Color(0xFFEFF6FF);
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      validator: validator,
      keyboardType: keyboardType,
      textInputAction: TextInputAction.next,
      style: GoogleFonts.nunito(fontSize: 15, color: const Color(0xFF1E293B)),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.nunito(color: const Color(0xFF94A3B8), fontSize: 14),
        prefixIcon: Icon(icon, color: accentColor, size: 20),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: fillColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: accentColor, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
    );
  }
}
