import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:resik/features/b3/warga/b3_info_screen.dart';
import 'package:resik/features/b3/warga/b3_riwayat_screen.dart';
import 'package:resik/features/home/laporan_screen.dart';

class _RouteObserver extends NavigatorObserver {
  bool replacedRoute = false;
  int poppedRoutes = 0;

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    replacedRoute = true;
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    poppedRoutes++;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('B3 history back opens B3 registration when it is a root route', (
    tester,
  ) async {
    final observer = _RouteObserver();
    await tester.pumpWidget(
      MaterialApp(
        navigatorObservers: [observer],
        home: const B3RiwayatScreen(),
      ),
    );

    await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
    await tester.pumpAndSettle();

    expect(observer.replacedRoute, isTrue);
    expect(find.byType(B3InfoScreen), findsOneWidget);
  });

  testWidgets('B3 history back returns to its caller when pushed', (
    tester,
  ) async {
    final observer = _RouteObserver();
    await tester.pumpWidget(
      MaterialApp(
        navigatorObservers: [observer],
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const B3RiwayatScreen()),
              ),
              child: const Text('Buka riwayat'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka riwayat'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
    await tester.pumpAndSettle();

    expect(observer.poppedRoutes, 1);
    expect(find.text('Buka riwayat'), findsOneWidget);
  });

  testWidgets('report back opens home when report is a root route', (
    tester,
  ) async {
    final observer = _RouteObserver();
    await tester.pumpWidget(
      MaterialApp(navigatorObservers: [observer], home: const LaporanScreen()),
    );

    await tester.tap(find.byIcon(Icons.arrow_back_ios_new).first);
    await tester.pump(const Duration(milliseconds: 500));

    expect(observer.replacedRoute, isTrue);
  });
}
