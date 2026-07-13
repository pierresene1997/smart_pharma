import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_pharma/main.dart';

void main() {
  testWidgets('L’application démarre sans erreur', (WidgetTester tester) async {
    // Lance l’application
    await tester.pumpWidget(const SmartPharmaApp());

    // Vérifie que l’app se lance (au moins un widget MaterialApp)
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
