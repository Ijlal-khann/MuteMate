import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/utils/responsive_helper.dart';

// --- Dummy Data Model (replace with your actual model later) ---
class Lesson {
  final String id;
  String title;
  String category;
  int videoCount;

  Lesson({
    required this.id,
    required this.title,
    required this.category,
    required this.videoCount,
  });
}
// --- End of Dummy Data Model ---

class LessonManagementScreen extends StatefulWidget {
  static const String routeName = '/lesson-management';
  const LessonManagementScreen({super.key});

  @override
  State<LessonManagementScreen> createState() => _LessonManagementScreenState();
}

class _LessonManagementScreenState extends State<LessonManagementScreen> {
  // --- Dummy Data (replace with your actual data from Firebase) ---
  final List<Lesson> _lessons = [
    Lesson(id: '1', title: 'Basic Greetings', category: 'Level 1', videoCount: 8),
    Lesson(id: '2', title: 'Food & Drinks', category: 'Level 2', videoCount: 12),
    Lesson(id: '3', title: 'Family Members', category: 'Level 2', videoCount: 10),
    Lesson(id: '4', title: 'Daily Actions', category: 'Level 3', videoCount: 15),
  ];
  // --- End of Dummy Data ---

  void _showActionSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.grey.shade800,
      ),
    );
  }

  // Placeholder for Add/Edit Lesson Dialog
  void _showLessonDialog({Lesson? lesson}) {
    final isEditing = lesson != null;
    final titleController = TextEditingController(text: isEditing ? lesson.title : '');
    final categoryController = TextEditingController(text: isEditing ? lesson.category : '');
    final videoCountController = TextEditingController(text: isEditing ? lesson.videoCount.toString() : '');

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(isEditing ? 'Edit Lesson' : 'Add New Lesson'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: titleController, decoration: const InputDecoration(labelText: 'Lesson Title')),
                TextField(controller: categoryController, decoration: const InputDecoration(labelText: 'Category (e.g., Level 1)')),
                TextField(controller: videoCountController, decoration: const InputDecoration(labelText: 'Number of Videos'), keyboardType: TextInputType.number),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                // TODO: Implement save logic to update or add a lesson
                _showActionSnackbar(isEditing ? 'Lesson updated!' : 'Lesson added!');
                Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final Color primaryColor = const Color(0xFF2C3E50);

    return Scaffold(
      backgroundColor: const Color(0xFFECF0F1),
      appBar: AppBar(
        title: Text('Lesson Management', style: GoogleFonts.nunito(fontWeight: FontWeight.bold)),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),
      body: ListView.builder(
        padding: ResponsiveHelper.responsivePadding(context),
        itemCount: _lessons.length,
        itemBuilder: (context, index) {
          final lesson = _lessons[index];
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            elevation: 2,
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              leading: CircleAvatar(
                backgroundColor: Colors.green.shade100,
                child: Icon(Icons.library_books_outlined, color: Colors.green.shade700),
              ),
              title: Text(lesson.title, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('${lesson.category} - ${lesson.videoCount} videos'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, color: Colors.blue),
                    onPressed: () => _showLessonDialog(lesson: lesson),
                    tooltip: 'Edit Lesson',
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () {
                      // TODO: Implement delete logic
                      _showActionSnackbar('Deleting ${lesson.title}...');
                    },
                    tooltip: 'Delete Lesson',
                  ),
                ],
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showLessonDialog(),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        tooltip: 'Add New Lesson',
        child: const Icon(Icons.add),
      ),
    );
  }
}