import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/utils/responsive_helper.dart';

// --- Dummy Data Models ---
class Quiz {
  final String id;
  final String lessonId;
  final String lessonTitle;
  final List<Question> questions;

  Quiz({required this.id, required this.lessonId, required this.lessonTitle, required this.questions});
}

class Question {
  final String id;
  String text;
  List<String> options;
  int correctOptionIndex;

  Question({required this.id, required this.text, required this.options, required this.correctOptionIndex});
}
// --- End of Dummy Data Models ---

class QuizManagementScreen extends StatefulWidget {
  static const String routeName = '/quiz-management';
  const QuizManagementScreen({super.key});

  @override
  State<QuizManagementScreen> createState() => _QuizManagementScreenState();
}

class _QuizManagementScreenState extends State<QuizManagementScreen> {
  // --- Dummy Data ---
  final List<Quiz> _quizzes = [
    Quiz(
      id: 'q1',
      lessonId: 'l1',
      lessonTitle: 'Basic Greetings',
      questions: [
        Question(id: 'q1_1', text: "What is the sign for 'Hello'?", options: ['A) The correct sign', 'B) An incorrect sign', 'C) Another sign', 'D) A final sign'], correctOptionIndex: 0),
        Question(id: 'q1_2', text: "What is the sign for 'Goodbye'?", options: ['A) Wrong', 'B) Wrong again', 'C) Still wrong', 'D) Correct'], correctOptionIndex: 3),
      ],
    ),
    Quiz(
      id: 'q2',
      lessonId: 'l2',
      lessonTitle: 'Food & Drinks',
      questions: [
        Question(id: 'q2_1', text: "What is the sign for 'Water'?", options: ['A) Not this one', 'B) This is it!', 'C) Nope', 'D) Not here'], correctOptionIndex: 1),
      ],
    ),
  ];
  // --- End of Dummy Data ---

  void _showQuestionDialog({Question? question, required Quiz parentQuiz}) {
    final isEditing = question != null;
    final _formKey = GlobalKey<FormState>();

    final textController = TextEditingController(text: isEditing ? question.text : '');
    final optionsControllers = [
      TextEditingController(text: isEditing ? question.options[0] : ''),
      TextEditingController(text: isEditing ? question.options[1] : ''),
      TextEditingController(text: isEditing ? question.options[2] : ''),
      TextEditingController(text: isEditing ? question.options[3] : ''),
    ];
    int? _selectedCorrectIndex = isEditing ? question.correctOptionIndex : 0;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: Text(isEditing ? 'Edit Question' : 'Add New Question'),
          content: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return Form(
                key: _formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: textController,
                        decoration: const InputDecoration(labelText: 'Question Text', hintText: 'e.g., What is the sign for...?'),
                        validator: (value) => (value?.isEmpty ?? true) ? 'Please enter a question' : null,
                      ),
                      const SizedBox(height: 16),
                      ...List.generate(4, (index) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: TextFormField(
                            controller: optionsControllers[index],
                            decoration: InputDecoration(labelText: 'Option ${index + 1}'),
                            validator: (value) => (value?.isEmpty ?? true) ? 'Please enter an option' : null,
                          ),
                        );
                      }),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<int>(
                        value: _selectedCorrectIndex,
                        decoration: const InputDecoration(labelText: 'Correct Answer'),
                        items: const [
                          DropdownMenuItem(value: 0, child: Text('Option 1')),
                          DropdownMenuItem(value: 1, child: Text('Option 2')),
                          DropdownMenuItem(value: 2, child: Text('Option 3')),
                          DropdownMenuItem(value: 3, child: Text('Option 4')),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _selectedCorrectIndex = value;
                          });
                        },
                        validator: (value) => value == null ? 'Please select a correct answer' : null,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                if (_formKey.currentState!.validate()) {
                  // TODO: Implement actual save logic
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Question saved successfully!')));
                  Navigator.pop(context);
                }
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
        // NEW: Added the back button
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text('Quiz Control', style: GoogleFonts.nunito(fontWeight: FontWeight.bold)),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),
      body: ListView.builder(
        padding: ResponsiveHelper.responsivePadding(context),
        itemCount: _quizzes.length,
        itemBuilder: (context, index) {
          final quiz = _quizzes[index];
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            elevation: 2,
            clipBehavior: Clip.antiAlias,
            child: ExpansionTile(
              leading: CircleAvatar(
                backgroundColor: Colors.orange.shade100,
                child: Icon(Icons.quiz_outlined, color: Colors.orange.shade800),
              ),
              title: Text(quiz.lessonTitle, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('${quiz.questions.length} questions'),
              children: [
                ...quiz.questions.map((question) {
                  return ListTile(
                    title: Text(question.text),
                    subtitle: Text('Correct: ${question.options[question.correctOptionIndex]}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(icon: const Icon(Icons.edit_outlined, size: 20), onPressed: () => _showQuestionDialog(question: question, parentQuiz: quiz)),
                        IconButton(icon: const Icon(Icons.delete_outline, size: 20, color: Colors.red), onPressed: () {}),
                      ],
                    ),
                  );
                }).toList(),
                Padding(
                  padding: const EdgeInsets.only(right: 16.0, bottom: 8.0),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      icon: const Icon(Icons.add),
                      label: const Text('Add Question'),
                      onPressed: () => _showQuestionDialog(parentQuiz: quiz),
                    ),
                  ),
                )
              ],
            ),
          );
        },
      ),
    );
  }
}