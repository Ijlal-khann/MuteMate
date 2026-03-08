import 'dart:math';
import 'package:mutemate/services/supabase_service.dart';

// Platform-adaptive import: web → face_detection_web.dart, native → face_detection_mobile.dart
import 'face_detection_stub.dart'
    if (dart.library.html) 'face_detection_web.dart'
    if (dart.library.io) 'face_detection_mobile.dart';

export 'face_detection_stub.dart'
    if (dart.library.html) 'face_detection_web.dart'
    if (dart.library.io) 'face_detection_mobile.dart';

/// Central service for face recognition in MuteMate.
///
/// Responsibilities:
/// - Factory method to create the correct [FaceDetectionService] for the platform
/// - Supabase CRUD for the `face_embeddings` table
/// - Embedding comparison (Euclidean distance)
class FaceService {
  static const String _table = 'face_embeddings';

  // Euclidean distance threshold for face-api.js embeddings (L2-normalised, 128-dim).
  // Lower = stricter. face-api.js standard is 0.6; we use 0.45 to reject siblings/relatives.
  // Distance 0.45 ≈ cosine similarity 0.90 — requires a very close match.
  static const double _euclideanThreshold = 0.45;

  // ─── Factory ───────────────────────────────────────────────────────────────

  /// Returns the platform-appropriate [FaceDetectionService].
  static FaceDetectionService createDetectionService() =>
      FaceDetectionService();

  // ─── Supabase operations ───────────────────────────────────────────────────

  /// Upserts (insert or update) a face embedding for [userId].
  /// Called after every successful child login enrollment.
  static Future<bool> storeEmbedding(
    String userId,
    List<double> embedding,
  ) async {
    try {
      await SupabaseService.client.from(_table).upsert(
        {
          'user_id': userId,
          'embedding_vector': embedding,
          'updated_at': DateTime.now().toIso8601String(),
        },
        onConflict: 'user_id',
      );
      return true;
    } catch (e) {
      print('FaceService: storeEmbedding error: $e');
      return false;
    }
  }

  /// Retrieves the stored embedding for [userId], or null if not enrolled.
  static Future<List<double>?> fetchEmbedding(String userId) async {
    try {
      final row = await SupabaseService.client
          .from(_table)
          .select('embedding_vector')
          .eq('user_id', userId)
          .maybeSingle();

      if (row == null) return null;
      final raw = row['embedding_vector'];
      if (raw is List) return raw.map((v) => (v as num).toDouble()).toList();
      return null;
    } catch (e) {
      print('FaceService: fetchEmbedding error: $e');
      return null;
    }
  }

  /// Returns true if [userId] has a stored face embedding (i.e. has enrolled).
  static Future<bool> hasEnrolledFace(String userId) async {
    try {
      final row = await SupabaseService.client
          .from(_table)
          .select('id')
          .eq('user_id', userId)
          .maybeSingle();
      return row != null;
    } catch (e) {
      return false;
    }
  }

  /// Deletes the face embedding for [userId].
  /// Called from the parent dashboard "Reset Face Data" button.
  static Future<bool> deleteEnrollment(String userId) async {
    try {
      await SupabaseService.client
          .from(_table)
          .delete()
          .eq('user_id', userId);
      return true;
    } catch (e) {
      print('FaceService: deleteEnrollment error: $e');
      return false;
    }
  }

  // ─── Comparison ───────────────────────────────────────────────────────────

  /// Returns true if [live] matches [stored] using Euclidean distance.
  /// face-api.js produces L2-normalised 128-dim descriptors; Euclidean distance
  /// is the correct metric for those vectors.  Distance < [_euclideanThreshold]
  /// is required — this rejects siblings and other family members.
  static bool matchesStoredEmbedding(
    List<double> stored,
    List<double> live,
  ) {
    if (stored.isEmpty || live.isEmpty) return false;
    if (stored.length != live.length) return false;
    final distance = _euclideanDistance(stored, live);
    print('FaceService: euclidean distance = $distance (threshold = $_euclideanThreshold)');
    return distance < _euclideanThreshold;
  }

  static double _euclideanDistance(List<double> a, List<double> b) {
    double sum = 0;
    for (int i = 0; i < a.length; i++) {
      final diff = a[i] - b[i];
      sum += diff * diff;
    }
    return sqrt(sum);
  }
}
