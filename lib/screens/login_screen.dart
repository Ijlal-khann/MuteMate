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
import 'package:mutemate/services/foxie_feedback_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LoginScreen extends StatefulWidget {
  static const String routeName = '/login';
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Role-based colors
  static const Color _childPrimary = Color(0xFFFF6B6B);
  static const Color _childSecondary = Color(0xFFFF8E8E);
  static const Color _parentPrimary = Color(0xFF4A90E2);
  static const Color _parentSecondary = Color(0xFF357ABD);

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _obscure = true;
  String _role = 'child';

  LinearGradient get _roleGradient => _role == 'parent'
      ? const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_parentPrimary, _parentSecondary],
        )
      : const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_childPrimary, _childSecondary],
        );

  Color get _accentColor => _role == 'parent' ? _parentPrimary : _childPrimary;

  @override
  void dispose() {
    _emailController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;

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

        // Foxie Welcome Reaction
        if (userRole == 'child') {
          final prefs = await SharedPreferences.getInstance();
          final bool isFirstLogin = prefs.getBool('is_first_login') ?? true;
          
          if (isFirstLogin) {
            FoxieFeedbackService().welcomeRookie();
            await prefs.setBool('is_first_login', false);
          } else {
            FoxieFeedbackService().welcomeChamp();
          }
          
          // Wait a brief moment for the reaction to be seen before navigating
          await Future.delayed(const Duration(milliseconds: 1500));
        }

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
        // Trigger Foxie Angry Reaction
        if (_role == 'child') {
          FoxieFeedbackService().loginFailed();
        }
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] as String),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isKid = _role == 'child';
    final String subtitleText = isKid
        ? 'Learn sign language the fun way!'
        : 'Track and manage your child\'s progress';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Stack(
        children: [
          // Background Pattern
          Positioned.fill(
            child: Opacity(
              opacity: 0.03,
              child: Image.asset(
                'assets/dashboard/lectures_island.png', 
                repeat: ImageRepeat.repeat,
                scale: 2,
              ),
            ),
          ),
          
          SafeArea(
            child: SingleChildScrollView(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 450),
                  child: Column(
                    children: [
                      _buildHeader(subtitleText),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                        child: Column(
                          children: [
                            _buildRoleSelector(),
                            const SizedBox(height: 24),
                            _buildLoginForm(isKid),
                            const SizedBox(height: 24),
                            _buildFooter(),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(String subtitle) {
    return Container(
      width: double.infinity,
      height: 260,
      decoration: BoxDecoration(
        gradient: _roleGradient,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(40)),
        boxShadow: [
          BoxShadow(
            color: _accentColor.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Mascots peeking
          Positioned(
            left: -10,
            bottom: -20,
            child: Image.asset(
              'assets/dashboard/foxie_thumbs_up.png', // Swapped to 3D Foxie
              height: 140, // Slightly larger
            ).animate().slideX(begin: -1, end: 0, duration: 800.ms, curve: Curves.elasticOut),
          ),
          Positioned(
            right: -10,
            bottom: -15,
            child: Image.asset(
              'assets/dashboard/foxie_shy.png',
              height: 130, // Increased from 110
            ).animate().slideX(begin: 1, end: 0, duration: 800.ms, curve: Curves.elasticOut, delay: 200.ms),
          ),
          
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 8)),
                    ],
                  ),
                  child: ClipOval(
                    child: Image.asset('assets/logo.png', width: 90, height: 90),
                  ),
                ).animate(onPlay: (c) => c.repeat()).shimmer(duration: 3.seconds, color: Colors.white54),
                
                const SizedBox(height: 16),
                Text(
                  'MuteMate',
                  style: GoogleFonts.fredoka(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: GoogleFonts.nunito(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoleSelector() {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Row(
        children: [
          _buildRoleTab('Kid', 'child', Icons.face_retouching_natural_rounded),
          _buildRoleTab('Parent', 'parent', Icons.supervisor_account_rounded),
        ],
      ),
    );
  }

  Widget _buildRoleTab(String label, String value, IconData icon) {
    final bool isSelected = _role == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _role = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            gradient: isSelected ? _roleGradient : null,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: isSelected ? Colors.white : Colors.grey, size: 20),
              const SizedBox(width: 8),
              Text(
                label,
                style: GoogleFonts.fredoka(
                  color: isSelected ? Colors.white : Colors.grey,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoginForm(bool isKid) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 30, offset: const Offset(0, 10)),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            if (isKid)
              _buildField(
                controller: _usernameController,
                label: 'Username',
                icon: Icons.alternate_email_rounded,
                validator: (v) => (v?.isEmpty ?? true) ? 'Need a username!' : null,
              )
            else
              _buildField(
                controller: _emailController,
                label: 'Email Address',
                icon: Icons.email_rounded,
                keyboardType: TextInputType.emailAddress,
                validator: (v) => (v?.isEmpty ?? true) ? 'Email is required' : null,
              ),
            const SizedBox(height: 20),
            _buildField(
              controller: _passwordController,
              label: 'Password',
              icon: Icons.lock_rounded,
              obscureText: _obscure,
              suffixIcon: IconButton(
                icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility, color: Colors.grey),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
              validator: (v) => (v?.isEmpty ?? true) ? 'Password is required' : null,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => Navigator.pushNamed(context, ForgotPasswordScreen.routeName),
                child: Text('Forgot Password?', style: GoogleFonts.nunito(color: _accentColor, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: AnimatedButton(
                isPlayful: isKid,
                onPressed: _submit,
                backgroundColor: _accentColor,
                foregroundColor: Colors.white,
                borderRadius: BorderRadius.circular(16),
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text('Sign In', style: GoogleFonts.fredoka(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 500.ms, delay: 200.ms).slideY(begin: 0.1, end: 0);
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool obscureText = false,
    Widget? suffixIcon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      validator: validator,
      keyboardType: keyboardType,
      style: GoogleFonts.nunito(fontWeight: FontWeight.bold, color: Colors.blueGrey.shade800),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.nunito(color: Colors.grey.shade500, fontWeight: FontWeight.w600),
        prefixIcon: Icon(icon, color: _accentColor.withOpacity(0.7)),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: Colors.grey.shade50,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.grey.shade100)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: _accentColor, width: 2)),
        contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
      ),
    );
  }

  Widget _buildFooter() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          _role == 'child' ? "New explorer? " : "Don't have an account? ",
          style: GoogleFonts.nunito(color: Colors.blueGrey, fontWeight: FontWeight.w500),
        ),
        TextButton(
          onPressed: () => Navigator.pushNamed(context, SignUpScreen.routeName, arguments: _role),
          child: Text(
            'Create One',
            style: GoogleFonts.fredoka(color: _accentColor, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    ).animate().fadeIn(duration: 500.ms, delay: 600.ms);
  }
}
