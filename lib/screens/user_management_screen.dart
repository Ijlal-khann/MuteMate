import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/utils/responsive_helper.dart';

// --- Dummy Data Models (replace with your actual models later) ---
enum UserRole { student, parent }

class User {
  final String id;
  final String name;
  final String email;
  final UserRole role;
  bool isDisabled;

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.isDisabled = false,
  });
}
// --- End of Dummy Data Models ---

class UserManagementScreen extends StatefulWidget {
  static const String routeName = '/user-management';
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  // --- Dummy Data (replace with your actual data from Firebase) ---
  final List<User> _allUsers = [
    User(id: '1', name: 'Sarah (Parent)', email: 'sarah.p@email.com', role: UserRole.parent),
    User(id: '2', name: 'Alex (Student)', email: 'alex.s@email.com', role: UserRole.student),
    User(id: '3', name: 'John Doe (Parent)', email: 'john.d@email.com', role: UserRole.parent),
    User(id: '4', name: 'Jane Smith (Student)', email: 'jane.s@email.com', role: UserRole.student, isDisabled: true),
    User(id: '5', name: 'Mike Ross (Parent)', email: 'mike.r@email.com', role: UserRole.parent),
  ];

  List<User> _filteredUsers = [];
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _filteredUsers = _allUsers;
    _searchController.addListener(_filterUsers);
  }

  @override
  void dispose() {
    _searchController.removeListener(_filterUsers);
    _searchController.dispose();
    super.dispose();
  }

  void _filterUsers() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredUsers = _allUsers.where((user) {
        return user.name.toLowerCase().contains(query) ||
            user.email.toLowerCase().contains(query);
      }).toList();
    });
  }

  void _showActionSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.grey.shade800,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Color primaryColor = const Color(0xFF2C3E50);

    return Scaffold(
      backgroundColor: const Color(0xFFECF0F1),
      appBar: AppBar(
        title: Text('User Management', style: GoogleFonts.nunito(fontWeight: FontWeight.bold)),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Search and Filter Bar
          Padding(
            padding: ResponsiveHelper.responsivePadding(context),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by name or email...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          // User List
          Expanded(
            child: ListView.builder(
              itemCount: _filteredUsers.length,
              itemBuilder: (context, index) {
                final user = _filteredUsers[index];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 2,
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: user.role == UserRole.parent ? Colors.blue.shade100 : Colors.green.shade100,
                      child: Icon(
                        user.role == UserRole.parent ? Icons.person_outline : Icons.school_outlined,
                        color: user.role == UserRole.parent ? Colors.blue.shade700 : Colors.green.shade700,
                      ),
                    ),
                    title: Text(
                      user.name,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        decoration: user.isDisabled ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    subtitle: Text(user.email),
                    trailing: PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'disable') {
                          setState(() {
                            user.isDisabled = !user.isDisabled;
                          });
                          _showActionSnackbar(user.isDisabled ? '${user.name} disabled.' : '${user.name} enabled.');
                        } else if (value == 'delete') {
                          // TODO: Implement delete logic
                          _showActionSnackbar('Deleting ${user.name}...');
                        } else if (value == 'reset') {
                          // TODO: Implement password reset logic
                          _showActionSnackbar('Sending password reset to ${user.name}...');
                        }
                      },
                      itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                        PopupMenuItem<String>(
                          value: 'disable',
                          child: Text(user.isDisabled ? 'Enable User' : 'Disable User'),
                        ),
                        const PopupMenuItem<String>(
                          value: 'reset',
                          child: Text('Reset Password'),
                        ),
                        const PopupMenuItem<String>(
                          value: 'delete',
                          child: Text('Delete User', style: TextStyle(color: Colors.red)),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}