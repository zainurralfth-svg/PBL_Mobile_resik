import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:resik/features/b3/petugas/b3_ditandai_dijemput_screen.dart';

void main() {
  List<TextField> quantityFields(WidgetTester tester) => tester
      .widgetList<TextField>(find.byType(TextField))
      .where((field) => field.decoration?.suffixText != null)
      .toList();

  testWidgets('only shows kg input for kg items', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: B3DitandaiDijemputScreen(
          idTask: 1,
          items: const [
            {'jenis_b3': 'Oli Motor', 'satuan': 'kg'},
          ],
        ),
      ),
    );

    final fields = quantityFields(tester);
    expect(fields, hasLength(1));
    expect(fields.single.decoration?.suffixText, 'kg');
  });

  testWidgets('only shows liter input for liter items', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: B3DitandaiDijemputScreen(
          idTask: 1,
          items: const [
            {'jenis_b3': 'Oli Bekas', 'satuan': 'liter'},
          ],
        ),
      ),
    );

    final fields = quantityFields(tester);
    expect(fields, hasLength(1));
    expect(fields.single.decoration?.suffixText, 'liter');
  });
}
