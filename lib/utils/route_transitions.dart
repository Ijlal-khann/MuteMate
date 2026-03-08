import 'package:flutter/material.dart';

/// Custom page route with smooth transitions
class CustomPageRoute<T> extends PageRouteBuilder<T> {
  final Widget child;
  final RouteTransitionType transitionType;

  CustomPageRoute({
    required this.child,
    this.transitionType = RouteTransitionType.slide,
  }) : super(
          pageBuilder: (context, animation, secondaryAnimation) => child,
          transitionDuration: const Duration(milliseconds: 300),
          reverseTransitionDuration: const Duration(milliseconds: 250),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            switch (transitionType) {
              case RouteTransitionType.slide:
                return SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(1.0, 0.0),
                    end: Offset.zero,
                  ).animate(CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeInOut,
                  )),
                  child: child,
                );
              case RouteTransitionType.fade:
                return FadeTransition(
                  opacity: animation,
                  child: child,
                );
              case RouteTransitionType.scale:
                return ScaleTransition(
                  scale: Tween<double>(
                    begin: 0.8,
                    end: 1.0,
                  ).animate(CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOut,
                  )),
                  child: FadeTransition(
                    opacity: animation,
                    child: child,
                  ),
                );
              case RouteTransitionType.slideFade:
                return SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0.0, 0.1),
                    end: Offset.zero,
                  ).animate(CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOut,
                  )),
                  child: FadeTransition(
                    opacity: animation,
                    child: child,
                  ),
                );
            }
          },
        );
}

enum RouteTransitionType {
  slide,
  fade,
  scale,
  slideFade,
}

/// Helper function to create a route with custom transition
Route<T> createRoute<T extends Object?>(
  Widget child, {
  RouteTransitionType transitionType = RouteTransitionType.slideFade,
}) {
  return CustomPageRoute<T>(
    child: child,
    transitionType: transitionType,
  );
}










