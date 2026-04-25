import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/services/auth_service.dart';
import 'package:mutemate/services/supabase_service.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:mutemate/widgets/animated_button.dart';

class SignUpScreen extends StatefulWidget {
  static const String routeName = '/sign-up';
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  static const Color _childPrimary = Color(0xFFFF6B6B);
  static const Color _childSecondary = Color(0xFFFF8E8E);
  static const Color _parentPrimary = Color(0xFF4A90E2);
  static const Color _parentSecondary = Color(0xFF357ABD);

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _childEmailController = TextEditingController();
  
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isCheckingUsername = false;
  bool _isCheckingChildEmail = false;
  String? _usernameError;
  String? _childEmailError;
  String? _lastCheckedUsername;
  String? _lastCheckedEmail;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _childEmailController.dispose();
    super.dispose();
  }

  bool _isValidEmail(String email) {
    return RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$').hasMatch(email);
  }

  Future<void> _checkUsername(String username) async {
    if (username.isEmpty) return;
    final normalized = username.trim().toLowerCase();
    if (normalized == _lastCheckedUsername?.toLowerCase()) return;
    
    setState(() {
      _isCheckingUsername = true;
      _usernameError = null;
      _lastCheckedUsername = username.trim();
    });
    
    try {
      final isAvailable = await SupabaseService.isUsernameAvailable(username.trim());
      if (mounted) {
        setState(() {
          _isCheckingUsername = false;
          if (!isAvailable) _usernameError = 'Already taken! Try another one.';
        });
        _formKey.currentState?.validate();
      }
    } catch (e) {
      if (mounted) setState(() => _isCheckingUsername = false);
    }
  }

  Future<void> _checkChildEmail(String email) async {
    if (email.isEmpty || !_isValidEmail(email)) return;
    final normalized = email.trim().toLowerCase();
    if (normalized == _lastCheckedEmail?.toLowerCase()) return;

    setState(() {
      _isCheckingChildEmail = true;
      _childEmailError = null;
      _lastCheckedEmail = email.trim();
    });

    try {
      final childExists = await SupabaseService.childEmailExists(email.trim());
      if (mounted) {
        setState(() {
          _isCheckingChildEmail = false;
          if (!childExists) _childEmailError = 'Hmm, we couldn\'t find that email.';
        });
        _formKey.currentState?.validate();
      }
    } catch (e) {
      if (mounted) setState(() => _isCheckingChildEmail = false);
    }
  }

  void _submitForm() async {
    final role = ModalRoute.of(context)!.settings.arguments as String? ?? 'child';
    if (!_formKey.currentState!.validate()) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    final result = await AuthService.signUp(
      email: _emailController.text.trim(),
      password: _passwordController.text,
      name: _nameController.text.trim(),
      role: role,
      username: role == 'child' ? _usernameController.text.trim() : null,
      childEmail: role == 'parent' ? _childEmailController.text.trim() : null,
    );

    if (mounted) Navigator.of(context).pop();

    if (mounted) {
      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Welcome to MuteMate! 🎉'), backgroundColor: Colors.green, behavior: SnackBarBehavior.floating),
        );
        Navigator.of(context).pop();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'] as String), backgroundColor: Colors.red, behavior: SnackBarBehavior.floating),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = (ModalRoute.of(context)?.settings.arguments as String?) ?? 'child';
    final isParent = role == 'parent';
    final isKid = role == 'child';
    
    final Color primaryColor = isParent ? _parentPrimary : _childPrimary;
    final Color secondaryColor = isParent ? _parentSecondary : _childSecondary;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Stack(
        children: [
          // Header Background
          Container(
            height: 220,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [primaryColor, secondaryColor],
              ),
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(40)),
            ),
            child: Stack(
              children: [
                Positioned(
                  left: -20,
                  bottom: -10,
                  child: Opacity(
                    opacity: 0.2,
                    child: Image.asset('assets/dashboard/fox_mascot.png', height: 140),
                  ),
                ),
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Join MuteMate',
                        style: GoogleFonts.fredoka(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isKid ? 'Start your signing adventure!' : 'Connect with your child\'s learning',
                        style: GoogleFonts.nunito(color: Colors.white.withOpacity(0.9), fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          SafeArea(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 160),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: _buildFormCard(isKid, isParent, primaryColor),
                  ),
                  const SizedBox(height: 24),
                  _buildBackButton(primaryColor),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormCard(bool isKid, bool isParent, Color accentColor) {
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
            _buildField(
              controller: _nameController,
              label: 'Full Name',
              icon: Icons.person_rounded,
              accentColor: accentColor,
              validator: (v) => (v?.isEmpty ?? true) ? 'What\'s your name?' : null,
            ),
            const SizedBox(height: 16),
            _buildField(
              controller: _emailController,
              label: 'Email Address',
              icon: Icons.email_rounded,
              accentColor: accentColor,
              keyboardType: TextInputType.emailAddress,
              validator: (v) => !_isValidEmail(v ?? '') ? 'Enter a valid email' : null,
            ),
            if (isKid) ...[
              const SizedBox(height: 16),
              _buildField(
                controller: _usernameController,
                label: 'Choose a Username',
                icon: Icons.alternate_email_rounded,
                accentColor: accentColor,
                onChanged: _checkUsername,
                suffixIcon: _isCheckingUsername 
                  ? const SizedBox(width: 20, height: 20, child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator(strokeWidth: 2)))
                  : (_usernameError != null ? const Icon(Icons.error_outline, color: Colors.red) : null),
                validator: (v) => _usernameError,
              ),
            ],
            if (isParent) ...[
              const SizedBox(height: 16),
              _buildField(
                controller: _childEmailController,
                label: "Child's Registered Email",
                icon: Icons.child_care_rounded,
                accentColor: accentColor,
                onChanged: _checkChildEmail,
                helperText: 'Connect to your child\'s existing account',
                validator: (v) => _childEmailError,
              ),
            ],
            const SizedBox(height: 16),
            _buildField(
              controller: _passwordController,
              label: 'Password',
              icon: Icons.lock_rounded,
              accentColor: accentColor,
              obscureText: _obscurePassword,
              suffixIcon: IconButton(
                icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility, color: Colors.grey),
                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
              ),
              validator: (v) => (v?.length ?? 0) < 6 ? 'At least 6 characters' : null,
            ),
            const SizedBox(height: 16),
            _buildField(
              controller: _confirmPasswordController,
              label: 'Confirm Password',
              icon: Icons.check_circle_rounded,
              accentColor: accentColor,
              obscureText: _obscureConfirmPassword,
              validator: (v) => v != _passwordController.text ? 'Passwords don\'t match' : null,
            ),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              child: AnimatedButton(
                isPlayful: isKid,
                onPressed: _submitForm,
                backgroundColor: accentColor,
                foregroundColor: Colors.white,
                borderRadius: BorderRadius.circular(16),
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text('Create Account', style: GoogleFonts.fredoka(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 500.ms).slideY(begin: 0.1, end: 0);
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required Color accentColor,
    bool obscureText = false,
    Widget? suffixIcon,
    TextInputType? keyboardType,
    String? helperText,
    String? Function(String?)? validator,
    void Function(String)? onChanged,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      validator: validator,
      keyboardType: keyboardType,
      onChanged: onChanged,
      style: GoogleFonts.nunito(fontWeight: FontWeight.bold, color: Colors.blueGrey.shade800),
      decoration: InputDecoration(
        labelText: label,
        helperText: helperText,
        labelStyle: GoogleFonts.nunito(color: Colors.grey.shade500, fontWeight: FontWeight.w600),
        prefixIcon: Icon(icon, color: accentColor.withOpacity(0.7)),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: Colors.grey.shade50,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.grey.shade100)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: accentColor, width: 2)),
        contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
      ),
    );
  }

  Widget _buildBackButton(Color color) {
    return TextButton(
      onPressed: () => Navigator.of(context).pop(),
      child: Text('Already have an account? Sign In', style: GoogleFonts.fredoka(color: color, fontWeight: FontWeight.bold)),
    ).animate().fadeIn(duration: 500.ms, delay: 400.ms);
  }
}
