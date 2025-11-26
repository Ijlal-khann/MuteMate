import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:confetti/confetti.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:fluttermoji/fluttermoji.dart';
import 'package:mutemate/services/avatar_service.dart';
import 'package:mutemate/services/supabase_service.dart';
import 'package:mutemate/screens/avatar_customizer_screen.dart';

class AvatarGiftScreen extends StatefulWidget {
  static const String routeName = '/avatar-gift';
  
  const AvatarGiftScreen({super.key});

  @override
  State<AvatarGiftScreen> createState() => _AvatarGiftScreenState();
}

class _AvatarGiftScreenState extends State<AvatarGiftScreen> {
  late ConfettiController _confettiController;
  bool _giftOpened = false;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(duration: const Duration(seconds: 3));
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  Future<void> _claimGift() async {
    setState(() {
      _giftOpened = true;
    });
    
    // Play confetti
    _confettiController.play();
    
    // Wait for animation
    await Future.delayed(const Duration(milliseconds: 1500));
    
    // Navigate to Fluttermoji customizer
    if (mounted) {
      Navigator.of(context).pushReplacementNamed(
        AvatarCustomizerScreen.routeName,
        arguments: {'isFirstTime': true},
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      body: Stack(
        children: [
          // Confetti
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              particleDrag: 0.05,
              emissionFrequency: 0.05,
              numberOfParticles: 50,
              gravity: 0.1,
              shouldLoop: false,
              colors: const [
                Colors.green,
                Colors.blue,
                Colors.pink,
                Colors.orange,
                Colors.purple,
                Colors.yellow,
              ],
            ),
          ),
          
          // Content
          SafeArea(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Welcome text
                  Text(
                    'Welcome to MuteMate!',
                    style: GoogleFonts.nunito(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.purple.shade700,
                    ),
                  )
                      .animate()
                      .fadeIn(duration: 600.ms)
                      .slideY(begin: -0.3, end: 0),
                  
                  const SizedBox(height: 16),
                  
                  Text(
                    "Create your avatar!\n(1 free option per category)",
                    textAlign: TextAlign.center,
                    style: GoogleFonts.nunito(
                      fontSize: 18,
                      color: Colors.grey[700],
                    ),
                  )
                      .animate(delay: 300.ms)
                      .fadeIn(duration: 600.ms)
                      .slideY(begin: -0.3, end: 0),
                  
                  const SizedBox(height: 48),
                  
                  // Gift box
                  if (!_giftOpened)
                    GestureDetector(
                      onTap: _claimGift,
                      child: Container(
                        width: 200,
                        height: 200,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Colors.pink.shade300,
                              Colors.purple.shade400,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.purple.withOpacity(0.3),
                              blurRadius: 20,
                              spreadRadius: 5,
                            ),
                          ],
                        ),
                        child: Stack(
                          children: [
                            // Gift bow
                            Positioned(
                              top: 10,
                              left: 0,
                              right: 0,
                              child: Center(
                                child: Icon(
                                  Icons.card_giftcard,
                                  size: 80,
                                  color: Colors.white.withOpacity(0.9),
                                ),
                              ),
                            ),
                            // Sparkles
                            Positioned(
                              top: 20,
                              right: 20,
                              child: Icon(
                                Icons.auto_awesome,
                                size: 30,
                                color: Colors.yellow.shade300,
                              )
                                  .animate(onPlay: (controller) => controller.repeat())
                                  .shimmer(duration: 2000.ms)
                                  .shake(duration: 2000.ms),
                            ),
                          ],
                        ),
                      ),
                    )
                        .animate()
                        .scale(delay: 600.ms, duration: 800.ms, curve: Curves.elasticOut)
                        .shimmer(delay: 600.ms, duration: 1000.ms),
                  
                  // Revealed preview
                  if (_giftOpened)
                    Container(
                      width: 200,
                      height: 200,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.purple.withOpacity(0.3),
                            blurRadius: 20,
                            spreadRadius: 5,
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          FluttermojiCircleAvatar(
                            radius: 60,
                            backgroundColor: Colors.grey[200]!,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Your Avatar!',
                            style: GoogleFonts.nunito(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    )
                        .animate()
                        .scale(duration: 600.ms, curve: Curves.elasticOut)
                        .fadeIn(duration: 400.ms),
                  
                  const SizedBox(height: 32),
                  
                  // Claim button
                  if (!_giftOpened)
                    SizedBox(
                      width: 250,
                      height: 60,
                      child: FilledButton(
                        onPressed: _claimGift,
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.green,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.card_giftcard, size: 28),
                            const SizedBox(width: 12),
                            Text(
                              'Tap to Claim!',
                              style: GoogleFonts.nunito(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                        .animate(delay: 1200.ms)
                        .fadeIn(duration: 600.ms)
                        .slideY(begin: 0.3, end: 0)
                        .shimmer(delay: 1200.ms, duration: 2000.ms),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
