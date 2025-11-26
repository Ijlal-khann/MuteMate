import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/utils/responsive_helper.dart';

// --- Dummy Data Models ---
enum GameType { timed, difficulty, simple }

class GameSettings {
  final String id;
  final GameType type;
  String name;
  String description;
  bool isEnabled;
  int? timeLimit; // in seconds, nullable for non-timed games
  double? difficulty; // e.g., 1.0 to 5.0, nullable for simple games

  GameSettings({
    required this.id,
    required this.type,
    required this.name,
    required this.description,
    this.isEnabled = true,
    this.timeLimit,
    this.difficulty,
  });
}
// --- End of Dummy Data Models ---

class GameSettingsScreen extends StatefulWidget {
  static const String routeName = '/game-settings';
  const GameSettingsScreen({super.key});

  @override
  State<GameSettingsScreen> createState() => _GameSettingsScreenState();
}

class _GameSettingsScreenState extends State<GameSettingsScreen> {
  // --- Dummy Data ---
  final List<GameSettings> _games = [
    GameSettings(id: 'g1', type: GameType.difficulty, name: 'Sign Match Battle', description: 'Match the sign to the correct word.', difficulty: 3.0),
    GameSettings(id: 'g2', type: GameType.difficulty, name: 'Gesture Quest', description: 'Complete missions by signing correctly.', difficulty: 4.0),
    GameSettings(id: 'g3', type: GameType.timed, name: 'Time Sign Hero', description: 'Identify signs within a time limit.', timeLimit: 45),
  ];
  // --- End of Dummy Data ---

  // Professional Edit Game Settings Dialog
  void _showGameSettingsDialog(GameSettings game) {
    final _formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: game.name);
    final timeLimitController = TextEditingController(text: game.timeLimit?.toString() ?? '');

    // Temporary state for the dialog
    double currentDifficulty = game.difficulty ?? 3.0;
    bool isEnabled = game.isEnabled;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: Text('Edit: ${game.name}', style: GoogleFonts.nunito(fontWeight: FontWeight.bold)),
          content: StatefulBuilder(
            builder: (BuildContext context, StateSetter setStateDialog) {
              return Form(
                key: _formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: nameController,
                        decoration: const InputDecoration(labelText: 'Game Name', border: OutlineInputBorder()),
                        validator: (value) => (value?.isEmpty ?? true) ? 'Name cannot be empty' : null,
                      ),
                      const SizedBox(height: 20),
                      // Conditionally show difficulty slider
                      if (game.type == GameType.difficulty) ...[
                        Text('Difficulty: ${currentDifficulty.toStringAsFixed(0)} / 5'),
                        Slider(
                          value: currentDifficulty,
                          min: 1,
                          max: 5,
                          divisions: 4,
                          label: currentDifficulty.round().toString(),
                          onChanged: (double value) {
                            setStateDialog(() => currentDifficulty = value);
                          },
                        ),
                      ],
                      // Conditionally show time limit field
                      if (game.type == GameType.timed)
                        TextFormField(
                          controller: timeLimitController,
                          decoration: const InputDecoration(labelText: 'Time Limit (seconds)', border: OutlineInputBorder()),
                          keyboardType: TextInputType.number,
                          validator: (value) => (value?.isEmpty ?? true) ? 'Please enter a time limit' : null,
                        ),
                      const SizedBox(height: 10),
                      SwitchListTile(
                        title: const Text('Game Enabled'),
                        value: isEnabled,
                        onChanged: (bool value) {
                          setStateDialog(() => isEnabled = value);
                        },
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
                  // Update the main state when the form is valid and saved
                  setState(() {
                    game.name = nameController.text;
                    game.isEnabled = isEnabled;
                    if (game.type == GameType.difficulty) {
                      game.difficulty = currentDifficulty;
                    }
                    if (game.type == GameType.timed) {
                      game.timeLimit = int.tryParse(timeLimitController.text) ?? 60;
                    }
                  });
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Game settings saved!')));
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
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text('Game Settings', style: GoogleFonts.nunito(fontWeight: FontWeight.bold)),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),
      body: ListView.builder(
        padding: ResponsiveHelper.responsivePadding(context),
        itemCount: _games.length,
        itemBuilder: (context, index) {
          final game = _games[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            elevation: 3,
            child: Padding(
              padding: ResponsiveHelper.responsivePadding(context),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: Colors.purple.shade100,
                        child: Icon(Icons.videogame_asset_outlined, color: Colors.purple.shade600),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          game.name,
                          style: GoogleFonts.nunito(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ),
                      Switch(
                        value: game.isEnabled,
                        onChanged: (value) => setState(() => game.isEnabled = value),
                        activeColor: Colors.purple.shade600,
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  // Display current settings
                  if (game.difficulty != null)
                    Text('Difficulty: ${game.difficulty?.toStringAsFixed(0)} / 5'),
                  if (game.timeLimit != null)
                    Text('Time Limit: ${game.timeLimit} seconds'),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Edit Settings'),
                      onPressed: () => _showGameSettingsDialog(game),
                    ),
                  )
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}