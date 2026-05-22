import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:opencv_dart/opencv_dart.dart' as cv;

class ColorDetectionService {
  static const Map<String, List<List<int>>> colorRanges = {
    'Red': [
      [0, 50, 50], [10, 255, 255],
      [160, 50, 50], [179, 255, 255]
    ],
    'Orange': [
      [10, 50, 50], [25, 255, 255]
    ],
    'Yellow': [
      [25, 50, 50], [35, 255, 255]
    ],
    'Green': [
      [35, 50, 50], [85, 255, 255]
    ],
    'Cyan': [
      [85, 50, 50], [95, 255, 255]
    ],
    'Blue': [
      [95, 50, 50], [130, 255, 255]
    ],
    'Purple': [
      [130, 50, 50], [160, 255, 255]
    ],
    'Pink': [
      [150, 50, 50], [170, 255, 255]
    ],
    'Brown': [
      [10, 100, 20], [20, 255, 100]
    ],
    'Gray': [
      [0, 0, 50], [179, 50, 200]
    ],
    'Black': [
      [0, 0, 0], [179, 255, 50]
    ],
    'White': [
      [0, 0, 200], [179, 50, 255]
    ],
  };

  // Thresholds for color detection
  static const double SIGNIFICANT_COLOR_THRESHOLD = 0.30; // 30% for secondary color to be significant
  static const double DOMINANT_COLOR_THRESHOLD = 0.40;   // 40% for clear dominance
  static const double MULTI_COLOR_THRESHOLD = 0.35;      // If second color is 35%+, it's multi-color

  Future<Map<String, dynamic>> detectColorWithMultiFlag(File imageFile) async {
    cv.Mat? img;
    cv.Mat? hsv;

    try {
      debugPrint("🎨 Starting OpenCV color detection");

      img = await cv.imreadAsync(imageFile.path);

      if (img.rows == 0 || img.cols == 0) {
        debugPrint("⚠️ Image load failed");
        return {'color': 'White', 'isMultiColor': false};
      }

      debugPrint('📐 Image dimensions: ${img.cols}x${img.rows}');

      hsv = cv.cvtColor(img, cv.COLOR_BGR2HSV);
      debugPrint('✅ Converted to HSV color space');

      final result = await _analyzeColorsWithMultiFlag(hsv);
      debugPrint('🏆 Final result: ${result['color']} (isMultiColor: ${result['isMultiColor']})');

      return result;
    } catch (e, stackTrace) {
      debugPrint("❌ Color detection error: $e");
      debugPrint(stackTrace.toString());
      return {'color': 'White', 'isMultiColor': false};
    } finally {
      img?.dispose();
      hsv?.dispose();
    }
  }

  // Keep original method for backward compatibility
  Future<String> detectDominantColor(File imageFile) async {
    final result = await detectColorWithMultiFlag(imageFile);
    return result['color'];
  }

  Future<Map<String, dynamic>> _analyzeColorsWithMultiFlag(cv.Mat hsv) async {
    Map<String, int> colorCounts = {};
    int sampledPixels = 0;

    final rows = hsv.rows;
    final cols = hsv.cols;

    // Dynamic sampling based on image size
    int step = 10;
    if (rows * cols > 1000000) {
      step = 20; // For very large images (>1MP), sample less
    }

    debugPrint('🔍 Sampling pixels with step: $step');

    for (int y = 0; y < rows; y += step) {
      for (int x = 0; x < cols; x += step) {
        try {
          final pixel = hsv.at<cv.Vec3b>(y, x);

          final h = pixel.val[0];
          final s = pixel.val[1];
          final v = pixel.val[2];

          final color = _classifyPixelColor(h, s, v);

          if (color != null) {
            colorCounts[color] = (colorCounts[color] ?? 0) + 1;
            sampledPixels++;
          }
        } catch (e) {
          continue;
        }
      }
    }

    debugPrint('📊 Sampled $sampledPixels pixels for color analysis');

    if (colorCounts.isEmpty) {
      debugPrint('⚠️ No colors detected, returning White');
      return {'color': 'White', 'isMultiColor': false};
    }

    // Sort colors by count descending
    final sorted = colorCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // Log color distribution
    debugPrint('🎨 Color distribution:');
    for (var entry in sorted) {
      final percentage = (entry.value / sampledPixels * 100).toStringAsFixed(1);
      debugPrint('   ${entry.key}: ${entry.value} pixels ($percentage%)');
    }

    final dominantColor = sorted.first.key;
    final dominantPercentage = sorted.first.value / sampledPixels;

    debugPrint('🏆 Dominant color: $dominantColor (${(dominantPercentage * 100).toStringAsFixed(1)}%)');

    // Check if there's a clear dominant color
    if (dominantPercentage >= DOMINANT_COLOR_THRESHOLD) {
      debugPrint('✅ Clear dominant color detected: $dominantColor (${(dominantPercentage * 100).toStringAsFixed(1)}% >= 40%)');
      return {'color': dominantColor, 'isMultiColor': false};
    }

    // Check if there are multiple significant colors
    if (sorted.length > 1) {
      final secondColor = sorted[1].key;
      final secondPercentage = sorted[1].value / sampledPixels;

      // If second color is significant enough to be considered multi-color
      if (secondPercentage >= MULTI_COLOR_THRESHOLD) {
        debugPrint('🎨 Multiple significant colors detected: $dominantColor (${(dominantPercentage * 100).toStringAsFixed(1)}%) and $secondColor (${(secondPercentage * 100).toStringAsFixed(1)}%)');
        return {'color': dominantColor, 'isMultiColor': true};
      }
    }

    // If no clear dominance but also no significant second color, return the dominant color
    debugPrint('📌 Returning dominant color: $dominantColor');
    return {'color': dominantColor, 'isMultiColor': false};
  }

  String? _classifyPixelColor(int h, int s, int v) {
    // Check for black, white, and gray first (based on value and saturation)
    if (v < 50) return 'Black';
    if (s < 50 && v > 200) return 'White';
    if (s < 50 && v > 50 && v < 200) return 'Gray';

    // Check each predefined color range
    for (var entry in colorRanges.entries) {
      final ranges = entry.value;

      for (int i = 0; i < ranges.length; i += 2) {
        final lower = ranges[i];
        final upper = ranges[i + 1];

        if (h >= lower[0] &&
            h <= upper[0] &&
            s >= lower[1] &&
            s <= upper[1] &&
            v >= lower[2] &&
            v <= upper[2]) {
          return entry.key;
        }
      }
    }

    // Fallback: rough classification based on hue for saturated colors
    if (s > 50 && v > 50) {
      if (h < 10 || h > 170) return 'Red';
      if (h < 25) return 'Orange';
      if (h < 35) return 'Yellow';
      if (h < 85) return 'Green';
      if (h < 130) return 'Blue';
      if (h < 160) return 'Purple';
      return 'Pink';
    }

    return null;
  }

  Future<Map<String, double>> getColorDistribution(File imageFile) async {
    cv.Mat? img;
    cv.Mat? hsv;

    try {
      img = await cv.imreadAsync(imageFile.path);

      if (img.rows == 0 || img.cols == 0) {
        return {};
      }

      hsv = cv.cvtColor(img, cv.COLOR_BGR2HSV);

      Map<String, int> counts = {};
      int total = 0;

      for (int y = 0; y < hsv.rows; y += 10) {
        for (int x = 0; x < hsv.cols; x += 10) {
          try {
            final pixel = hsv.at<cv.Vec3b>(y, x);

            final h = pixel.val[0];
            final s = pixel.val[1];
            final v = pixel.val[2];

            final color = _classifyPixelColor(h, s, v);

            if (color != null) {
              counts[color] = (counts[color] ?? 0) + 1;
              total++;
            }
          } catch (e) {
            continue;
          }
        }
      }

      if (total == 0) return {};

      final distribution = <String, double>{};
      counts.forEach((key, value) {
        distribution[key] = value / total;
      });

      return distribution;
    } catch (e) {
      debugPrint("❌ Distribution error: $e");
      return {};
    } finally {
      img?.dispose();
      hsv?.dispose();
    }
  }
}