import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/services/auth_service.dart';
import 'package:mutemate/services/supabase_service.dart';
import 'package:mutemate/utils/responsive_helper.dart';

class SignUpScreen extends StatefulWidget {
  static const String routeName = '/sign-up';
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _usernameController = TextEditingController(); // For children only
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _childEmailController = TextEditingController(); // For parents only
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
    // Re-validate confirm password when password changes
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

  // Email validation regex
  bool _isValidEmail(String email) {
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );
    return emailRegex.hasMatch(email);
  }

  // Password strength validation
  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }
    if (value.length > 128) {
      return 'Password must be less than 128 characters';
    }
    // Optional: Check for at least one letter and one number
    if (!RegExp(r'[A-Za-z]').hasMatch(value)) {
      return 'Password must contain at least one letter';
    }
    return null;
  }

  // Check if username is available (for children)
  Future<void> _checkUsername(String username) async {
    if (username.isEmpty) {
      return;
    }

    // Normalize username for comparison
    final normalizedUsername = username.trim().toLowerCase();

    // Don't check the same username twice
    if (normalizedUsername == _lastCheckedUsername?.toLowerCase()) {
      return;
    }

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
          if (!isAvailable) {
            _usernameError = 'This username is already taken. Please choose a different username.';
          }
        });
        // Re-validate the form
        _formKey.currentState?.validate();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isCheckingUsername = false;
          _usernameError = 'Unable to verify username. Please check your connection and try again.';
          _lastCheckedUsername = null; // Allow retry
        });
      }
    }
  }

  // Check if child email exists (for parents) - reverted from username
  Future<void> _checkChildEmail(String email) async {
    if (email.isEmpty || !_isValidEmail(email)) {
      return;
    }

    // Normalize email for comparison
    final normalizedEmail = email.trim().toLowerCase();

    // Don't check the same email twice
    if (normalizedEmail == _lastCheckedEmail?.toLowerCase()) {
      return;
    }

    setState(() {
      _isCheckingChildEmail = true;
      _childEmailError = null;
      _lastCheckedEmail = email.trim();
    });

    try {
      // Use normalized email for checking
      final childExists = await SupabaseService.childEmailExists(email.trim());
      if (mounted) {
        setState(() {
          _isCheckingChildEmail = false;
          if (!childExists) {
            _childEmailError = 'This child email is not registered. Please ensure your child has signed up first.';
          }
        });
        // Re-validate the form
        _formKey.currentState?.validate();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isCheckingChildEmail = false;
          _childEmailError = 'Unable to verify child email. Please check your connection and try again.';
          _lastCheckedEmail = null; // Allow retry
        });
      }
    }
  }

  void _submitForm() async {
    // Get the role from route arguments
    final role = ModalRoute.of(context)!.settings.arguments as String? ?? 'child';
    
    // Validate form for all users
    if (!_formKey.currentState!.validate()) return;
    
    // For children, validate username is provided and available
    if (role == 'child') {
      final username = _usernameController.text.trim();
      if (username.isEmpty) {
        if (mounted) {
          setState(() {
            _usernameError = 'Username is required';
          });
          _formKey.currentState?.validate();
        }
        return;
      }
      
      // Verify username is available before submitting
      final isAvailable = await SupabaseService.isUsernameAvailable(username);
      if (!isAvailable) {
        if (mounted) {
          setState(() {
            _usernameError = 'This username is already taken. Please choose a different username.';
          });
          _formKey.currentState?.validate();
        }
        return;
      }
    }
    
    // For parents, child email is MANDATORY - verify it exists before submitting
    if (role == 'parent') {
      final childEmail = _childEmailController.text.trim();
      
      // Ensure child email is provided
      if (childEmail.isEmpty) {
        if (mounted) {
          setState(() {
            _childEmailError = 'Child email is required. Please enter the email your child used to register.';
          });
          _formKey.currentState?.validate();
        }
        return;
      }
      
      // Validate email format
      if (!_isValidEmail(childEmail)) {
        if (mounted) {
          setState(() {
            _childEmailError = 'Please enter a valid child email address.';
          });
          _formKey.currentState?.validate();
        }
        return;
      }
      
      // Verify child email exists in database
      try {
        final childExists = await SupabaseService.childEmailExists(childEmail);
        if (!childExists) {
          if (mounted) {
            setState(() {
              _childEmailError = 'This child email is not registered. Please ensure your child has signed up first with this email address.';
            });
            _formKey.currentState?.validate();
          }
          return;
        }
      } catch (e) {
        // If validation fails, don't allow registration
        if (mounted) {
          setState(() {
            _childEmailError = 'Unable to verify child email. Please check your connection and try again.';
          });
          _formKey.currentState?.validate();
        }
        return;
      }
    }
    
    // For admins, no additional validation needed (they just need email, name, password)

    // Show loading indicator
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );
    
    // For all users, use the email they provided (no auto-generation)
    final email = _emailController.text.trim();
    
    // Sign up with Supabase
    // For parents, childEmail is mandatory - ensure it's provided
    final childEmail = role == 'parent' ? _childEmailController.text.trim() : null;
    if (role == 'parent' && (childEmail == null || childEmail.isEmpty)) {
      if (mounted) {
        setState(() {
          _childEmailError = 'Child email is required. Please enter the email your child used to register.';
        });
        _formKey.currentState?.validate();
      }
      return;
    }
    
    final result = await AuthService.signUp(
      email: email,
      password: _passwordController.text,
      name: _nameController.text.trim(),
      role: role,
      username: role == 'child' ? _usernameController.text.trim() : null,
      childEmail: childEmail,
    );

    // Close loading dialog
    if (mounted) Navigator.of(context).pop();

    if (mounted) {
      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] as String),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.of(context).pop(); // Go back to the login screen
      } else {
        // Show detailed error message
        final errorMessage = result['message'] as String;
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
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
    // Determine the role passed from the login screen or smart role setup
    final route = ModalRoute.of(context);
    final role = (route?.settings.arguments as String?) ?? 'child';
    final isParent = role == 'parent';
    final isAdmin = role == 'admin';

    // Set theme colors based on role
    final Color primaryColor = isAdmin 
        ? Colors.grey.shade700 
        : (isParent ? Colors.indigo.shade400 : const Color(0xFF64B5F6));
    final String title = isAdmin 
        ? 'Create Admin Account' 
        : (isParent ? 'Create Parent Account' : 'Create Your Account');

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(title, style: GoogleFonts.nunito(fontWeight: FontWeight.bold)),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: ResponsiveHelper.responsivePadding(context),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildTextFormField(
                controller: _nameController,
                labelText: 'Full Name',
                icon: Icons.person_outline,
                activeColor: primaryColor,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Full name is required';
                  }
                  if (value.trim().length < 2) {
                    return 'Name must be at least 2 characters';
                  }
                  if (value.trim().length > 100) {
                    return 'Name must be less than 100 characters';
                  }
                  // Check for valid name (letters, spaces, hyphens, apostrophes)
                  if (!RegExp(r"^[a-zA-Z\s'-]+$").hasMatch(value.trim())) {
                    return 'Name can only contain letters, spaces, hyphens, and apostrophes';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              // Email field for all users (children, parents, admins)
              _buildTextFormField(
                controller: _emailController,
                labelText: 'Email',
                icon: Icons.email_outlined,
                activeColor: primaryColor,
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Email is required';
                  }
                  final email = value.trim();
                  if (!_isValidEmail(email)) {
                    return 'Please enter a valid email address';
                  }
                  if (email.length > 255) {
                    return 'Email must be less than 255 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              // Username field for children only (for login)
              if (role == 'child') ...[
                _buildTextFormField(
                  controller: _usernameController,
                  labelText: 'Username',
                  icon: Icons.alternate_email,
                  activeColor: primaryColor,
                  keyboardType: TextInputType.text,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Username is required';
                    }
                    final username = value.trim();
                    if (username.length < 3) {
                      return 'Username must be at least 3 characters';
                    }
                    if (username.length > 20) {
                      return 'Username must be less than 20 characters';
                    }
                    // Username can only contain letters, numbers, and underscores
                    if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(username)) {
                      return 'Username can only contain letters, numbers, and underscores';
                    }
                    // Show async validation error if exists
                    if (_usernameError != null) {
                      return _usernameError;
                    }
                    return null;
                  },
                  onChanged: (value) {
                    // Clear error when user types
                    if (_usernameError != null) {
                      setState(() {
                        _usernameError = null;
                        _lastCheckedUsername = null;
                      });
                    }
                    // Debounced check - wait 1.5 seconds after user stops typing
                    Future.delayed(const Duration(milliseconds: 1500), () {
                      if (mounted && 
                          value.trim().toLowerCase() == _usernameController.text.trim().toLowerCase() &&
                          value.trim().isNotEmpty &&
                          value.trim().length >= 3 &&
                          value.trim().toLowerCase() != _lastCheckedUsername?.toLowerCase()) {
                        _checkUsername(value.trim());
                      }
                    });
                  },
                  suffixIcon: _isCheckingUsername
                      ? const Padding(
                          padding: EdgeInsets.all(12.0),
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : _usernameController.text.isNotEmpty &&
                              _usernameError == null &&
                              _usernameController.text.trim().length >= 3
                          ? Icon(
                              Icons.check_circle,
                              color: Colors.green,
                              size: 24,
                            )
                          : null,
                  helperText: 'Choose a unique username for logging in (3-20 characters, letters, numbers, and underscores only)',
                ),
                const SizedBox(height: 16),
              ],
              // Child email field for parents (reverted from username)
              if (isParent) ...[
                _buildTextFormField(
                  controller: _childEmailController,
                  labelText: "Your Child's Email",
                  icon: Icons.child_care_outlined,
                  activeColor: primaryColor,
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    // Child email is MANDATORY for parents
                    if (value == null || value.trim().isEmpty) {
                      return 'Child email is required. Please enter the email your child used to register.';
                    }
                    final email = value.trim();
                    if (!_isValidEmail(email)) {
                      return 'Please enter a valid child email address';
                    }
                    // Check if child email is same as parent email
                    if (email.toLowerCase() == _emailController.text.trim().toLowerCase()) {
                      return 'Child email cannot be the same as your email';
                    }
                    // Show async validation error if exists (child not found in database)
                    if (_childEmailError != null) {
                      return _childEmailError;
                    }
                    return null;
                  },
                  onChanged: (value) {
                    // Clear error when user types
                    if (_childEmailError != null) {
                      setState(() {
                        _childEmailError = null;
                        _lastCheckedEmail = null;
                      });
                    }
                    // Debounced check - wait 1.5 seconds after user stops typing
                    Future.delayed(const Duration(milliseconds: 1500), () {
                      if (mounted && 
                          value.trim().toLowerCase() == _childEmailController.text.trim().toLowerCase() &&
                          value.trim().isNotEmpty &&
                          _isValidEmail(value.trim()) &&
                          value.trim().toLowerCase() != _lastCheckedEmail?.toLowerCase()) {
                        _checkChildEmail(value.trim());
                      }
                    });
                  },
                  suffixIcon: _isCheckingChildEmail
                      ? const Padding(
                          padding: EdgeInsets.all(12.0),
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : _childEmailController.text.isNotEmpty &&
                              _childEmailError == null &&
                              _isValidEmail(_childEmailController.text.trim())
                          ? Icon(
                              Icons.check_circle,
                              color: Colors.green,
                              size: 24,
                            )
                          : null,
                  helperText: 'Enter the email your child used to register. This email must already exist in the system.',
                ),
                const SizedBox(height: 16),
              ],
              _buildTextFormField(
                controller: _passwordController,
                labelText: 'Password',
                icon: Icons.lock_outline,
                activeColor: primaryColor,
                isPassword: true,
                obscureText: _obscurePassword,
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                    color: Colors.grey[600],
                  ),
                  onPressed: () {
                    setState(() {
                      _obscurePassword = !_obscurePassword;
                    });
                  },
                ),
                validator: _validatePassword,
                helperText: 'Must be at least 6 characters with at least one letter',
              ),
              const SizedBox(height: 16),
              _buildTextFormField(
                controller: _confirmPasswordController,
                labelText: 'Confirm Password',
                icon: Icons.lock_outline,
                activeColor: primaryColor,
                isPassword: true,
                obscureText: _obscureConfirmPassword,
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscureConfirmPassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                    color: Colors.grey[600],
                  ),
                  onPressed: () {
                    setState(() {
                      _obscureConfirmPassword = !_obscureConfirmPassword;
                    });
                  },
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please confirm your password';
                  }
                  if (value != _passwordController.text) {
                    return 'Passwords do not match';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 32),
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: _submitForm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(
                    'Sign Up',
                    style: GoogleFonts.nunito(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Reusable text form field widget
  Widget _buildTextFormField({
    required TextEditingController controller,
    required String labelText,
    required IconData icon,
    required Color activeColor,
    TextInputType? keyboardType,
    bool isPassword = false,
    bool obscureText = false,
    Widget? suffixIcon,
    String? Function(String?)? validator,
    String? helperText,
    void Function(String)? onChanged,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: isPassword ? obscureText : false,
      keyboardType: keyboardType,
      textInputAction: TextInputAction.next,
      validator: validator,
      onChanged: onChanged,
      onFieldSubmitted: (value) {
        // For username field, check availability when user presses enter
        if (labelText == "Username" && value.isNotEmpty && value.length >= 3) {
          _checkUsername(value);
        } else if (labelText.contains("Child's Email") && value.isNotEmpty) {
          _checkChildEmail(value);
        }
      },
      decoration: InputDecoration(
        labelText: labelText,
        helperText: helperText,
        helperMaxLines: 2,
        prefixIcon: Icon(icon, color: activeColor),
        suffixIcon: suffixIcon,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: activeColor, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red, width: 2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red, width: 2),
        ),
      ),
    );
  }
}