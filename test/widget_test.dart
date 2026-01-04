// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:google_sheet/main.dart';

void main() {
  testWidgets('Renderiza Home com campo Spreadsheet ID e botões principais', (WidgetTester tester) async {
    await tester.pumpWidget(const SheetsApp());

    // Título na AppBar
    expect(find.text('Google Sheets - Vistorias'), findsOneWidget);
    // Campo Spreadsheet ID
    expect(find.widgetWithText(TextField, 'Spreadsheet ID'), findsOneWidget);
    // Botões Login Google, Logout, Vistorias
    expect(find.widgetWithText(ElevatedButton, 'Login Google'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Logout'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Vistorias'), findsOneWidget);
  });
}
