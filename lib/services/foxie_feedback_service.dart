import 'package:flutter/material.dart';
import 'dart:async';

enum FoxiePose {
  thumbsUp,
  clap,
  angry,
  champion,
  sad,
  shy
}

class FoxieReaction {
  final FoxiePose pose;
  final String message;
  final String animationStyle; // bounce, slide, zoom, peek

  FoxieReaction({
    required this.pose,
    required this.message,
    required this.animationStyle,
  });
}

class FoxieFeedbackService extends ChangeNotifier {
  static final FoxieFeedbackService _instance = FoxieFeedbackService._internal();
  factory FoxieFeedbackService() => _instance;
  FoxieFeedbackService._internal();

  FoxieReaction? _currentReaction;
  FoxieReaction? get currentReaction => _currentReaction;

  Timer? _hideTimer;

  void trigger(FoxieReaction reaction) {
    _currentReaction = reaction;
    notifyListeners();

    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(milliseconds: 3500), () {
      _currentReaction = null;
      notifyListeners();
    });
  }

  String getImagePath(FoxiePose pose) {
    switch (pose) {
      case FoxiePose.thumbsUp: return 'assets/dashboard/foxie_thumbs_up.png';
      case FoxiePose.clap: return 'assets/dashboard/foxie_clap.png';
      case FoxiePose.angry: return 'assets/dashboard/foxie_angry.png';
      case FoxiePose.champion: return 'assets/dashboard/foxie_champion.png';
      case FoxiePose.sad: return 'assets/dashboard/foxie_sad.png';
      case FoxiePose.shy: return 'assets/dashboard/foxie_shy.png';
    }
  }

  // Pre-defined triggers
  void welcomeRookie() => trigger(FoxieReaction(
    pose: FoxiePose.thumbsUp, 
    message: "Welcome to the Team, Rookie! Let's win!", 
    animationStyle: "bounce"
  ));

  void welcomeChamp() => trigger(FoxieReaction(
    pose: FoxiePose.clap, 
    message: "Welcome back, Champ! Ready for a match?", 
    animationStyle: "slide"
  ));

  void loginFailed() => trigger(FoxieReaction(
    pose: FoxiePose.angry, 
    message: "Hey! Enter the right pass, Athlete!", 
    animationStyle: "shake"
  ));

  void game3Stars() => trigger(FoxieReaction(
    pose: FoxiePose.champion, 
    message: "LEGENDARY! You're a Pro!", 
    animationStyle: "zoom"
  ));

  void game2Stars() => trigger(FoxieReaction(
    pose: FoxiePose.thumbsUp, 
    message: "Good Job! But you can improve!", 
    animationStyle: "bob"
  ));

  void game1Star() => trigger(FoxieReaction(
    pose: FoxiePose.sad, 
    message: "Do again, please? I know you can!", 
    animationStyle: "slide_slow"
  ));

  void peekShop() => trigger(FoxieReaction(
    pose: FoxiePose.shy, 
    message: "Everything looks so cool! Let's shop together!", 
    animationStyle: "peek"
  ));
}
