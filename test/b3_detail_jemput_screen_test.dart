import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:resik/features/b3/petugas/b3_detail_jemput_screen.dart';

class _RouteObserver extends NavigatorObserver {
  bool replacedRoute = false;
  int poppedRoutes = 0;

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    poppedRoutes++;
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    replacedRoute = true;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('disables pickup action when status is completed', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: B3DetailJemputScreen(
          dataWarga: {'status': 'selesai', 'bisa_dijemput': true, 'items': []},
          fallbackBuilder: (_) => const Scaffold(body: Text('Daftar warga')),
        ),
      ),
    );

    final button = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Sudah Dijemput'),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('keeps pickup update available while awaiting verification', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: B3DetailJemputScreen(
          dataWarga: {
            'status_db': 'menunggu_verifikasi',
            'bisa_dijemput': true,
            'items': [],
          },
          fallbackBuilder: (_) => const Scaffold(body: Text('Daftar warga')),
        ),
      ),
    );

    final button = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Perbarui Data Penjemputan'),
    );
    expect(button.onPressed, isNotNull);
  });

  testWidgets('back from a root detail route opens its fallback screen', (
    tester,
  ) async {
    final observer = _RouteObserver();
    await tester.pumpWidget(
      MaterialApp(
        navigatorObservers: [observer],
        home: B3DetailJemputScreen(
          dataWarga: const {},
          fallbackBuilder: (_) => const Scaffold(body: Text('Daftar warga')),
        ),
      ),
    );

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    expect(observer.replacedRoute, isTrue);
    expect(find.text('Daftar warga'), findsOneWidget);
  });

  testWidgets('back from a pushed detail route returns to its caller', (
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
                MaterialPageRoute(
                  builder: (_) => B3DetailJemputScreen(
                    dataWarga: const {},
                    fallbackBuilder: (_) =>
                        const Scaffold(body: Text('Daftar warga')),
                  ),
                ),
              ),
              child: const Text('Buka detail'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka detail'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    expect(observer.poppedRoutes, 1);
    expect(observer.replacedRoute, isFalse);
    expect(find.text('Buka detail'), findsOneWidget);
  });
}
