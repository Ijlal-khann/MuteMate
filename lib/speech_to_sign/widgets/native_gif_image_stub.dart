import 'package:flutter/material.dart';

/// Non-web stub — returns null so callers fall back to Image.network().
Widget? buildNativeWebImage(
  String url, {
  BoxFit fit = BoxFit.contain,
  Widget Function()? loadingBuilder,
  Widget Function()? errorBuilder,
}) =>
    null;
