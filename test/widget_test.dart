import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vox_music/main.dart';

void main() {
  testWidgets('VoxMusicApp loads smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const VoxMusicApp());
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
