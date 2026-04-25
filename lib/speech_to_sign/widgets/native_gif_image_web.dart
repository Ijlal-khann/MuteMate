// ignore: depend_on_referenced_packages
import 'dart:ui_web' as ui_web;
import 'package:flutter/material.dart';
// ignore: depend_on_referenced_packages
import 'package:web/web.dart' as web;

/// Web implementation — registers a native HTML <img> element as a
/// platform view so the browser loads and animates GIFs natively.
Widget? buildNativeWebImage(
  String url, {
  BoxFit fit = BoxFit.contain,
  Widget Function()? loadingBuilder,
  Widget Function()? errorBuilder,
}) {
  final viewType = 'gif-img-${url.hashCode}';

  ui_web.platformViewRegistry.registerViewFactory(viewType, (int viewId) {
    final img = web.HTMLImageElement()
      ..src = url
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.objectFit = _cssObjectFit(fit);
    return img;
  });

  return SizedBox.expand(
    child: HtmlElementView(viewType: viewType),
  );
}

String _cssObjectFit(BoxFit fit) {
  switch (fit) {
    case BoxFit.contain:
      return 'contain';
    case BoxFit.cover:
      return 'cover';
    case BoxFit.fill:
      return 'fill';
    case BoxFit.fitWidth:
    case BoxFit.fitHeight:
    case BoxFit.scaleDown:
      return 'scale-down';
    case BoxFit.none:
      return 'none';
  }
}
