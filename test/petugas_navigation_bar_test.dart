import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:resik/features/admin/petugas_bottom_nav.dart';
import 'package:resik/features/b3/petugas/b3_ringkasan_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('petugas navigation bar has clear labels and a taller target', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          bottomNavigationBar: PetugasBottomNav(
            active: PetugasNavItem.penjemputan,
          ),
        ),
      ),
    );

    for (final label in ['Home', 'Scan', 'Penjemputan', 'Riwayat']) {
      expect(find.text(label), findsOneWidget);
    }

    final homeItem = find
        .ancestor(of: find.text('Home'), matching: find.byType(Container))
        .first;
    expect(tester.getSize(homeItem).height, greaterThanOrEqualTo(64));
  });

  testWidgets('ringkasan muatan does not show the petugas navigation bar', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: B3RingkasanScreen()));
    await tester.pumpAndSettle();

    expect(find.byType(PetugasBottomNav), findsNothing);
  });

  testWidgets('hides Scan for petugas roles without the scan feature', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          bottomNavigationBar: PetugasBottomNav(
            active: PetugasNavItem.home,
            showScan: false,
          ),
        ),
      ),
    );

    expect(find.text('Scan'), findsNothing);
    expect(find.text('Penjemputan'), findsOneWidget);
    expect(find.text('Riwayat'), findsOneWidget);
  });
}
