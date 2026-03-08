import 'dart:ui' as ui;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class CertificateService {
  /// Generates a certificate image with the given child name and date
  /// Returns the image bytes for web, or file path for mobile/desktop
  static Future<Uint8List> generateCertificate(
    String childName,
    String date,
  ) async {
    try {
      // Step 1: Load the certificate template from assets
      final ByteData data = await rootBundle.load('assets/certificate_template.png');
      final Uint8List bytes = data.buffer.asUint8List();

      // Step 2: Decode the image
      final ui.Codec codec = await ui.instantiateImageCodec(bytes);
      final ui.FrameInfo frameInfo = await codec.getNextFrame();
      final ui.Image templateImage = frameInfo.image;

      final int imageWidth = templateImage.width;
      final int imageHeight = templateImage.height;

      // Step 3: Create a canvas to draw on
      final ui.PictureRecorder recorder = ui.PictureRecorder();
      final Canvas canvas = Canvas(recorder);

      // Step 4: Draw the template image
      final Paint paint = Paint();
      canvas.drawImage(templateImage, Offset.zero, paint);

      // Step 5: Set up text positioning (adjusted for certificate template)
        double nameOffsetX = imageWidth * 0.5;   // Keep centered
        double nameOffsetY = imageHeight * 0.64; // MOVED UP
        double dateOffsetX = imageWidth * 0.29;  // MOVED LEFT significantly
        double dateOffsetY = imageHeight * 0.85; // MOVED UP slightly

      // Step 6: Draw the child's name
      final TextPainter namePainter = TextPainter(
        text: TextSpan(
          text: childName,
          style: const TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w500,
            color: Color(0xFF2C3E7D), // Navy blue to match certificate
            fontFamily: 'Times New Roman',
            letterSpacing: 1.0,
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: ui.TextDirection.ltr,
      );
      namePainter.layout();

      // Center the name text horizontally
      final double nameX = nameOffsetX - (namePainter.width / 2);
      namePainter.paint(canvas, Offset(nameX, nameOffsetY));

      // Step 7: Draw the date
      final TextPainter datePainter = TextPainter(
        text: TextSpan(
          text: date,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w500,
            color: Color(0xFF2C3E7D), // Navy blue to match certificate
            fontFamily: 'Times New Roman',
            letterSpacing: 0.5,
          ),
        ),
        textAlign: TextAlign.left,
        textDirection: ui.TextDirection.ltr,
      );
      datePainter.layout();
      datePainter.paint(canvas, Offset(dateOffsetX, dateOffsetY));

      // Step 8: Convert canvas to image
      final ui.Picture picture = recorder.endRecording();
      final ui.Image finalImage = await picture.toImage(imageWidth, imageHeight);
      final ByteData? pngBytes = await finalImage.toByteData(format: ui.ImageByteFormat.png);

      if (pngBytes == null) {
        throw Exception('Failed to convert image to PNG bytes');
      }

      return pngBytes.buffer.asUint8List();
    } catch (e) {
      throw Exception('Failed to generate certificate: $e');
    }
  }
}
