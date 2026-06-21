import 'dart:ui';

/// A Stroop stimulus: a color word displayed in a different color
class ColorWord {
  final String word;
  final Color displayColor;
  final Color meaningColor;

  ColorWord({
    required this.word,
    required this.displayColor,
    required this.meaningColor,
  });
}

/// Color mappings for Stroop test — index-based, language-agnostic.
class StroopColors {
  static const List<Color> colorValues = [
    Color(0xFFEF4444), // index 0: red
    Color(0xFF3B82F6), // index 1: blue
    Color(0xFF10B981), // index 2: green
    Color(0xFFF59E0B), // index 3: yellow
    Color(0xFF8B5CF6), // index 4: purple
    Color(0xFFF97316), // index 5: orange
  ];

  static Color colorFromIndex(int index) => colorValues[index % colorValues.length];
}
