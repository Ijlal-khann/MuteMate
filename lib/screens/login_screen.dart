import 'package:flutter/material.dart';
import 'package:mutemate/screens/admin_dashboard_screen.dart';
import 'package:mutemate/screens/face_enrollment_screen.dart';
import 'package:mutemate/screens/forgot_password_screen.dart';
import 'package:mutemate/screens/sign_up_screen.dart';
import 'package:mutemate/screens/dashboard_screen.dart';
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
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController(); // For children
  final TextEditingController _passwordController = TextEditingController();
  bool _obscure = true;
  String _role = 'child'; // 'child', 'parent', or 'admin'

  @override
  void dispose() {
    _emailController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;

    // Show loading indicator
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    // Sign in with Supabase
    // For children, use username; for parents/admins, use email
    final result = await AuthService.signIn(
      email: _role == 'child' ? '' : _emailController.text.trim(), // Email not needed for children
      password: _passwordController.text,
      username: _role == 'child' ? _usernameController.text.trim() : null,
    );

    // Close loading dialog
    if (mounted) Navigator.of(context).pop();

    if (mounted) {
      if (result['success'] == true) {
        final userProfile = result['userProfile'] as UserModel?;
        final userRole = userProfile?.role ?? _role;

        // Navigate based on user's actual role from database
        if (userRole == 'parent') {
          Navigator.pushReplacementNamed(context, ParentDashboardScreen.routeName);
        } else if (userRole == 'admin') {
          Navigator.pushReplacementNamed(context, AdminDashboardScreen.routeName);
        } else { // 'child' → go to face enrollment first (captures face on every login)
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
    // Determine colors and text based on the selected role
    final bool isAdmin = _role == 'admin';
    final bool isParent = _role == 'parent';
    final bool isKid = _role == 'child';
    
    final String subtitleText = isAdmin 
        ? 'Administrator Access' 
        : (isParent 
            ? 'Track and manage your child\'s progress' 
            : 'Learn sign language the fun way!');
    
    // Role-based color schemes
    final Color primaryButtonColor = isAdmin 
        ? const Color(0xFF009688) // Teal for admin
        : (isParent 
            ? const Color(0xFF42A5F5) // Blue for parents
            : const Color(0xFFFF6B6B)); // Vibrant red for kids
    
    final Color backgroundColor = isAdmin
        ? const Color(0xFF009688) // Solid Teal for admin
        : (isParent
            ? const Color(0xFF42A5F5) // Solid Blue for parents
            : const Color(0xFFFF6B6B)); // Solid Red for kids

    // Determine background image based on role
    final String backgroundImage = isAdmin
        ? 'assets/admin_login.png'
        : (isParent
            ? 'assets/parent_login.png'
            : 'assets/child_login.png');

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        bottom: false,
        child: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            image: DecorationImage(
              image: AssetImage(backgroundImage),
              fit: BoxFit.cover,
            ),
          ),
          child: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  backgroundColor.withOpacity(0.7),
                  backgroundColor.withOpacity(0.85),
                ],
              ),
            ),
            child: SingleChildScrollView(
            padding: ResponsiveHelper.responsivePadding(context),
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
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    SizedBox(
                      height: ResponsiveHelper.responsiveSpacing(
                        context,
                        mobile: 30,
                        tablet: 40,
                        desktop: 50,
                      ),
                    ),
                      // App Logo and Title
                      Column(
                        children: <Widget>[
                          Container(
                            padding: EdgeInsets.all(ResponsiveHelper.responsiveSpacing(context, mobile: 16, tablet: 20, desktop: 24)),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: primaryButtonColor.withOpacity(0.3),
                                  blurRadius: 20,
                                  spreadRadius: 2,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: Image.asset(
                                'assets/logo.png',
                                width: ResponsiveHelper.responsiveIconSize(context, mobile: 60, tablet: 70, desktop: 80),
                                height: ResponsiveHelper.responsiveIconSize(context, mobile: 60, tablet: 70, desktop: 80),
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Icon(
                                    isAdmin ? Icons.admin_panel_settings_rounded : (isParent ? Icons.family_restroom : Icons.handshake_rounded),
                                    size: ResponsiveHelper.responsiveIconSize(context, mobile: 50, tablet: 60, desktop: 70),
                                    color: primaryButtonColor,
                                  );
                                },
                              ),
                            ),
                          )
                              .animate()
                              .scale(
                                begin: const Offset(0.5, 0.5),
                                end: const Offset(1.0, 1.0),
                                duration: isKid ? 600.ms : 400.ms,
                                curve: isKid ? Curves.elasticOut : Curves.easeOut,
                              )
                              .fadeIn(duration: 400.ms),
                          SizedBox(height: ResponsiveHelper.responsiveSpacing(context, mobile: 16, tablet: 20, desktop: 24)),
                          Text(
                            'MuteMate',
                            style: GoogleFonts.nunito(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: ResponsiveHelper.responsiveFontSize(context, mobile: 28, tablet: 32, desktop: 36),
                              letterSpacing: 1.2,
                              height: 1.2, // Prevent text clipping
                              shadows: [
                                Shadow(
                                  color: Colors.black.withOpacity(0.3),
                                  offset: const Offset(0, 2),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                            overflow: TextOverflow.visible,
                            maxLines: 1,
                          )
                              .animate()
                              .fadeIn(duration: 500.ms, delay: 200.ms)
                              .slideY(begin: -0.2, end: 0, delay: 200.ms),
                          SizedBox(height: ResponsiveHelper.responsiveSpacing(context, mobile: 6, tablet: 8, desktop: 10)),
                          Text(
                            subtitleText,
                            style: GoogleFonts.nunito(
                              color: Colors.white.withOpacity(0.9),
                              fontSize: ResponsiveHelper.responsiveFontSize(context, mobile: 14, tablet: 16, desktop: 18),
                              fontWeight: FontWeight.w500,
                              height: 1.4, // Prevent text clipping
                              shadows: [
                                Shadow(
                                  color: Colors.black.withOpacity(0.3),
                                  offset: const Offset(0, 2),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.visible,
                            maxLines: 2,
                          )
                              .animate()
                              .fadeIn(duration: 500.ms, delay: 400.ms)
                              .slideY(begin: 0.2, end: 0, delay: 400.ms),
                        ],
                      ),
                      SizedBox(height: ResponsiveHelper.responsiveSpacing(context, mobile: 24, tablet: 30, desktop: 36)),

                      // UPDATED: Role Selector with three options - Enhanced design
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Colors.white.withOpacity(0.95),
                              const Color(0xFFF5F5F5).withOpacity(0.95),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2),
                              blurRadius: 20,
                              offset: const Offset(0, 6),
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Row(
                          children: <Widget>[
                            _buildRoleButton(context, "Kid", 'child', primaryButtonColor, Icons.child_care, 0),
                            _buildRoleButton(context, "Parent", 'parent', primaryButtonColor, Icons.family_restroom, 1),
                            _buildRoleButton(context, "Admin", 'admin', primaryButtonColor, Icons.admin_panel_settings, 2),
                          ],
                        ),
                      )
                          .animate()
                          .fadeIn(duration: 500.ms, delay: 300.ms)
                          .slideY(begin: 0.2, end: 0, delay: 300.ms),
                      const SizedBox(height: 24),

                      // Form Fields - Role-based styling
                      Container(
                        padding: ResponsiveHelper.responsivePadding(context),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.95),
                          borderRadius: BorderRadius.circular(isKid ? 24 : (isParent ? 20 : 16)),
                          border: isAdmin 
                              ? Border.all(color: const Color(0xFFE0E0E0), width: 1)
                              : null,
                          boxShadow: [
                            BoxShadow(
                              color: isAdmin
                                  ? Colors.black.withOpacity(0.15)
                                  : (isParent
                                      ? Colors.black.withOpacity(0.18)
                                      : primaryButtonColor.withOpacity(0.25)),
                              blurRadius: isAdmin ? 20 : (isParent ? 25 : 30),
                              offset: const Offset(0, 6),
                              spreadRadius: isKid ? 2 : 0,
                            ),
                          ],
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              // Show username field for children, email for parents/admins
                              if (_role == 'child')
                                _buildTextFormField(
                                  controller: _usernameController,
                                  labelText: 'Username',
                                  icon: Icons.alternate_email,
                                  activeColor: primaryButtonColor,
                                  keyboardType: TextInputType.text,
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return 'Username is required';
                                    }
                                    if (value.trim().length < 3) {
                                      return 'Username must be at least 3 characters';
                                    }
                                    return null;
                                  },
                                )
                              else
                                _buildTextFormField(
                                  controller: _emailController,
                                  labelText: 'Email',
                                  icon: Icons.email_outlined,
                                  activeColor: primaryButtonColor,
                                  keyboardType: TextInputType.emailAddress,
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return 'Email is required';
                                    }
                                    final emailRegex = RegExp(
                                      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
                                    );
                                    if (!emailRegex.hasMatch(value.trim())) {
                                      return 'Please enter a valid email address';
                                    }
                                    return null;
                                  },
                                ),
                              const SizedBox(height: 16),
                              _buildTextFormField(
                                controller: _passwordController,
                                labelText: 'Password',
                                icon: Icons.lock_outline,
                                obscureText: _obscure,
                                activeColor: primaryButtonColor,
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Password is required';
                                  }
                                  return null;
                                },
                                suffixIcon: IconButton(
                                  onPressed: () => setState(() => _obscure = !_obscure),
                                  icon: Icon(_obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: Colors.grey[600]),
                                ),
                              ),
                              const SizedBox(height: 12),
                              // Hide "Forgot Password" for Admins
                              if (!isAdmin)
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: () => Navigator.pushNamed(context, ForgotPasswordScreen.routeName),
                                    style: TextButton.styleFrom(foregroundColor: primaryButtonColor),
                                    child: const Text('Forgot password?'),
                                  ),
                                ),
                              const SizedBox(height: 20),
                              AnimatedButton(
                                isPlayful: isKid,
                                onPressed: _submit,
                                backgroundColor: primaryButtonColor,
                                foregroundColor: Colors.white,
                                borderRadius: BorderRadius.circular(isKid ? 16 : (isParent ? 14 : 12)),
                                padding: EdgeInsets.symmetric(
                                  vertical: isKid ? 16 : (isParent ? 14 : 12),
                                  horizontal: isKid ? 24 : (isParent ? 20 : 16),
                                ),
                                child: Text(
                                  'Sign in',
                                  style: GoogleFonts.nunito(
                                    fontSize: isKid ? 16 : (isParent ? 15 : 14),
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: isAdmin ? 0.5 : 0,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                          .animate()
                          .fadeIn(duration: 500.ms, delay: 500.ms)
                          .slideY(begin: 0.2, end: 0, delay: 500.ms),
                      const SizedBox(height: 24),
                      // Show "Create Account" for child and parent roles only (not admin)
                      if (!isAdmin)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Text(
                              _role == 'child' ? 'New here?' : 'No account?',
                              style: TextStyle(
                                color: Colors.white,
                                shadows: [
                                  Shadow(
                                    color: Colors.black.withOpacity(0.3),
                                    offset: const Offset(0, 1),
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                // Pass the current role as an argument to the sign-up screen
                                Navigator.pushNamed(context, SignUpScreen.routeName, arguments: _role);
                              },
                              style: TextButton.styleFrom(foregroundColor: Colors.white),
                              child: Text(
                                _role == 'child' ? 'Create an account' : 'Sign up',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  shadows: [
                                    Shadow(
                                      color: Colors.black.withOpacity(0.3),
                                      offset: const Offset(0, 1),
                                      blurRadius: 4,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        )
                          .animate()
                          .fadeIn(duration: 500.ms, delay: 700.ms)
                          .slideY(begin: 0.2, end: 0, delay: 700.ms),
                      SizedBox(height: MediaQuery.of(context).padding.bottom + 40),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // UPDATED: Role button now takes a color, icon, and index for animation
  Widget _buildRoleButton(BuildContext context, String text, String roleValue, Color activeColor, IconData icon, int index) {
    final bool isSelected = _role == roleValue;
    // Different colors for each role
    final Color roleColor = roleValue == 'child' 
        ? const Color(0xFFFF6B6B) // Vibrant red for kids
        : roleValue == 'parent'
            ? const Color(0xFF42A5F5) // Blue for parents
            : const Color(0xFF009688); // Teal for admin
    
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _role = roleValue),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            gradient: isSelected
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      roleColor,
                      roleColor.withOpacity(0.8),
                    ],
                  )
                : null,
            color: isSelected ? null : roleColor.withOpacity(0.25),
            borderRadius: BorderRadius.circular(16),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: roleColor.withOpacity(0.4),
                      blurRadius: 12,
                      spreadRadius: 2,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: isSelected ? Colors.white : roleColor.withOpacity(0.85),
                size: 24,
              ),
              const SizedBox(height: 4),
              Text(
                text,
                textAlign: TextAlign.center,
                style: GoogleFonts.nunito(
                  color: isSelected ? Colors.white : roleColor,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                  fontSize: 13,
                  height: 1.2,
                ),
                overflow: TextOverflow.visible,
                maxLines: 1,
              ),
            ],
          ),
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 400.ms, delay: (index * 50).ms)
        .slideX(begin: -0.1, end: 0, delay: (index * 50).ms);
  }

  // UPDATED: Text form field now takes a color and adapts to role
  Widget _buildTextFormField({
    required TextEditingController controller,
    required String labelText,
    required IconData icon,
    required Color activeColor,
    bool obscureText = false,
    Widget? suffixIcon,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
  }) {
    final bool isAdmin = _role == 'admin';
    final bool isParent = _role == 'parent';
    final bool isKid = _role == 'child';
    
    final double borderRadius = isKid ? 16 : (isParent ? 14 : 12);
    final Color fillColor = isAdmin 
        ? Colors.white 
        : (isParent 
            ? const Color(0xFFFAFAFA) 
            : Colors.grey.shade50);
    
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      validator: validator,
      keyboardType: keyboardType,
      textInputAction: TextInputAction.next,
      style: TextStyle(
        fontSize: isAdmin ? 14 : (isParent ? 15 : 16),
        fontWeight: isAdmin ? FontWeight.w500 : FontWeight.normal,
      ),
      decoration: InputDecoration(
        labelText: labelText,
        labelStyle: TextStyle(
          color: Colors.grey[600],
          fontSize: isAdmin ? 13 : (isParent ? 14 : 15),
        ),
        prefixIcon: Icon(icon, color: activeColor, size: isAdmin ? 20 : (isParent ? 22 : 24)),
        suffixIcon: suffixIcon,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          borderSide: BorderSide(
            color: isAdmin ? const Color(0xFFE0E0E0) : Colors.grey.shade300,
            width: isAdmin ? 1 : 1.5,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          borderSide: BorderSide(
            color: isAdmin ? const Color(0xFFE0E0E0) : Colors.grey.shade300,
            width: isAdmin ? 1 : 1.5,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          borderSide: BorderSide(
            color: activeColor,
            width: isAdmin ? 1.5 : (isParent ? 2 : 2.5),
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          borderSide: const BorderSide(color: Colors.red, width: 2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          borderSide: const BorderSide(color: Colors.red, width: 2),
        ),
        filled: true,
        fillColor: fillColor,
        contentPadding: EdgeInsets.symmetric(
          horizontal: isAdmin ? 16 : (isParent ? 18 : 20),
          vertical: isAdmin ? 14 : (isParent ? 16 : 18),
        ),
      ),
    );
  }
}