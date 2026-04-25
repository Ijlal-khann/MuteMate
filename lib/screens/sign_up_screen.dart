import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/services/auth_service.dart';
import 'package:mutemate/services/supabase_service.dart';

class SignUpScreen extends StatefulWidget {
  static const String routeName = '/sign-up';
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  static const Color _navy = Color(0xFF1E3A8A);
  static const Color _navyLight = Color(0xFFEFF6FF);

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
  void initState() {
    super.initState();
    _passwordController.addListener(() {
      if (_confirmPasswordController.text.isNotEmpty) {
        _formKey.currentState?.validate();
      }
    });
  }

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

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (value.length < 6) return 'At least 6 characters required';
    if (value.length > 128) return 'Too long (max 128 characters)';
    if (!RegExp(r'[A-Za-z]').hasMatch(value)) return 'Must contain at least one letter';
    return null;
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
          if (!isAvailable) _usernameError = 'Username already taken. Please choose another.';
        });
        _formKey.currentState?.validate();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isCheckingUsername = false;
          _usernameError = 'Unable to verify username. Check your connection.';
          _lastCheckedUsername = null;
        });
      }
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
          if (!childExists) {
            _childEmailError =
                'Child email not found. Ensure your child has signed up first.';
          }
        });
        _formKey.currentState?.validate();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isCheckingChildEmail = false;
          _childEmailError = 'Unable to verify child email. Check your connection.';
          _lastCheckedEmail = null;
        });
      }
    }
  }

  void _submitForm() async {
    final role = ModalRoute.of(context)!.settings.arguments as String? ?? 'child';
    if (!_formKey.currentState!.validate()) return;

    if (role == 'child') {
      final username = _usernameController.text.trim();
      if (username.isEmpty) {
        setState(() => _usernameError = 'Username is required');
        _formKey.currentState?.validate();
        return;
      }
      final isAvailable = await SupabaseService.isUsernameAvailable(username);
      if (!isAvailable) {
        setState(() => _usernameError = 'Username already taken.');
        _formKey.currentState?.validate();
        return;
      }
    }

    if (role == 'parent') {
      final childEmail = _childEmailController.text.trim();
      if (childEmail.isEmpty) {
        setState(() => _childEmailError = 'Child email is required.');
        _formKey.currentState?.validate();
        return;
      }
      if (!_isValidEmail(childEmail)) {
        setState(() => _childEmailError = 'Enter a valid child email.');
        _formKey.currentState?.validate();
        return;
      }
      try {
        final childExists = await SupabaseService.childEmailExists(childEmail);
        if (!childExists) {
          setState(() => _childEmailError =
              'Child email not registered. Ensure your child signed up first.');
          _formKey.currentState?.validate();
          return;
        }
      } catch (e) {
        setState(() => _childEmailError = 'Unable to verify child email.');
        _formKey.currentState?.validate();
        return;
      }
    }

    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    final childEmail = role == 'parent' ? _childEmailController.text.trim() : null;
    final result = await AuthService.signUp(
      email: _emailController.text.trim(),
      password: _passwordController.text,
      name: _nameController.text.trim(),
      role: role,
      username: role == 'child' ? _usernameController.text.trim() : null,
      childEmail: childEmail,
    );

    if (mounted) Navigator.of(context).pop();

    if (mounted) {
      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] as String),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.of(context).pop();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] as String),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'OK',
              textColor: Colors.white,
              onPressed: () {},
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = (ModalRoute.of(context)?.settings.arguments as String?) ?? 'child';
    final isParent = role == 'parent';
    final isAdmin = role == 'admin';
    final String title = isAdmin
        ? 'Create Admin Account'
        : (isParent ? 'Create Parent Account' : 'Create Your Account');

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: _navy,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          title,
          style: GoogleFonts.nunito(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(20),
            bottomRight: Radius.circular(20),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 8),
            // Form card
            Container(
              padding: const EdgeInsets.all(20),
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
                    _buildField(
                      controller: _nameController,
                      label: 'Full Name',
                      icon: Icons.person_outline,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Full name is required';
                        if (v.trim().length < 2) return 'At least 2 characters';
                        if (!RegExp(r"^[a-zA-Z\s'-]+$").hasMatch(v.trim())) {
                          return 'Letters, spaces, hyphens and apostrophes only';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    _buildField(
                      controller: _emailController,
                      label: 'Email',
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Email is required';
                        if (!_isValidEmail(v.trim())) return 'Enter a valid email';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    if (role == 'child') ...[
                      _buildField(
                        controller: _usernameController,
                        label: 'Username',
                        icon: Icons.alternate_email,
                        helperText:
                            '3–20 characters, letters, numbers and underscores only',
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Username is required';
                          if (v.trim().length < 3) return 'At least 3 characters';
                          if (v.trim().length > 20) return 'Max 20 characters';
                          if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(v.trim())) {
                            return 'Letters, numbers and underscores only';
                          }
                          if (_usernameError != null) return _usernameError;
                          return null;
                        },
                        onChanged: (v) {
                          if (_usernameError != null) {
                            setState(() {
                              _usernameError = null;
                              _lastCheckedUsername = null;
                            });
                          }
                          Future.delayed(const Duration(milliseconds: 1500), () {
                            if (mounted &&
                                v.trim().toLowerCase() ==
                                    _usernameController.text.trim().toLowerCase() &&
                                v.trim().isNotEmpty &&
                                v.trim().length >= 3 &&
                                v.trim().toLowerCase() !=
                                    _lastCheckedUsername?.toLowerCase()) {
                              _checkUsername(v.trim());
                            }
                          });
                        },
                        suffixIcon: _isCheckingUsername
                            ? const Padding(
                                padding: EdgeInsets.all(12),
                                child: SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                              )
                            : (_usernameController.text.isNotEmpty &&
                                    _usernameError == null &&
                                    _usernameController.text.trim().length >= 3
                                ? const Icon(Icons.check_circle, color: Colors.green, size: 22)
                                : null),
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (isParent) ...[
                      _buildField(
                        controller: _childEmailController,
                        label: "Your Child's Email",
                        icon: Icons.child_care_outlined,
                        keyboardType: TextInputType.emailAddress,
                        helperText:
                            'Enter the email your child used to register.',
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Child email is required';
                          }
                          if (!_isValidEmail(v.trim())) return 'Enter a valid child email';
                          if (v.trim().toLowerCase() ==
                              _emailController.text.trim().toLowerCase()) {
                            return 'Child email cannot be the same as your email';
                          }
                          if (_childEmailError != null) return _childEmailError;
                          return null;
                        },
                        onChanged: (v) {
                          if (_childEmailError != null) {
                            setState(() {
                              _childEmailError = null;
                              _lastCheckedEmail = null;
                            });
                          }
                          Future.delayed(const Duration(milliseconds: 1500), () {
                            if (mounted &&
                                v.trim().toLowerCase() ==
                                    _childEmailController.text.trim().toLowerCase() &&
                                v.trim().isNotEmpty &&
                                _isValidEmail(v.trim()) &&
                                v.trim().toLowerCase() !=
                                    _lastCheckedEmail?.toLowerCase()) {
                              _checkChildEmail(v.trim());
                            }
                          });
                        },
                        suffixIcon: _isCheckingChildEmail
                            ? const Padding(
                                padding: EdgeInsets.all(12),
                                child: SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                              )
                            : (_childEmailController.text.isNotEmpty &&
                                    _childEmailError == null &&
                                    _isValidEmail(_childEmailController.text.trim())
                                ? const Icon(Icons.check_circle, color: Colors.green, size: 22)
                                : null),
                      ),
                      const SizedBox(height: 16),
                    ],
                    _buildField(
                      controller: _passwordController,
                      label: 'Password',
                      icon: Icons.lock_outline,
                      obscureText: _obscurePassword,
                      helperText: 'At least 6 characters with one letter',
                      validator: _validatePassword,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          color: Colors.grey[500],
                          size: 20,
                        ),
                        onPressed: () =>
                            setState(() => _obscurePassword = !_obscurePassword),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildField(
                      controller: _confirmPasswordController,
                      label: 'Confirm Password',
                      icon: Icons.lock_outline,
                      obscureText: _obscureConfirmPassword,
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Please confirm your password';
                        if (v != _passwordController.text) return 'Passwords do not match';
                        return null;
                      },
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureConfirmPassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          color: Colors.grey[500],
                          size: 20,
                        ),
                        onPressed: () => setState(
                            () => _obscureConfirmPassword = !_obscureConfirmPassword),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: _submitForm,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _navy,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 2,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                ),
                child: Text(
                  'Sign Up',
                  style: GoogleFonts.nunito(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    bool obscureText = false,
    Widget? suffixIcon,
    String? Function(String?)? validator,
    String? helperText,
    void Function(String)? onChanged,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textInputAction: TextInputAction.next,
      validator: validator,
      onChanged: onChanged,
      onFieldSubmitted: (v) {
        if (label == 'Username' && v.isNotEmpty && v.length >= 3) _checkUsername(v);
        if (label.contains("Child's Email") && v.isNotEmpty) _checkChildEmail(v);
      },
      style: GoogleFonts.nunito(fontSize: 15, color: const Color(0xFF1E293B)),
      decoration: InputDecoration(
        labelText: label,
        helperText: helperText,
        helperMaxLines: 2,
        labelStyle: GoogleFonts.nunito(color: const Color(0xFF94A3B8), fontSize: 14),
        prefixIcon: Icon(icon, color: _navy, size: 20),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: _navyLight,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _navy, width: 2),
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
