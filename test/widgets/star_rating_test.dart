import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:attention_forge/widgets/star_rating.dart';

void main() {
  testWidgets('StarRating renders 3 filled stars for stars=3', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: StarRating(stars: 3, size: 24))));
    expect(tester.takeException(), isNull);
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(3));
    expect(find.byIcon(Icons.star_outline_rounded), findsNWidgets(0));
  });

  testWidgets('StarRating renders 0 filled and 3 empty for stars=0', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: StarRating(stars: 0, size: 24))));
    expect(find.byIcon(Icons.star_rounded), findsNothing);
    expect(find.byIcon(Icons.star_outline_rounded), findsNWidgets(3));
  });
}
