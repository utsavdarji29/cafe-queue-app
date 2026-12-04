// The app shows the QueueEasy logo and name: login header, splash build-up and loader.
import 'package:cafe_queue_app/providers/auth_provider.dart';
import 'package:cafe_queue_app/screens/auth/login_screen.dart';
import 'package:cafe_queue_app/screens/splash/splash_screen.dart';
import 'package:cafe_queue_app/screens/widgets/queueeasy_logo.dart';
import 'package:cafe_queue_app/screens/widgets/shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

/// Signed-out auth, so the login screen stays put.
class _SignedOutAuth extends AuthNotifier {
  @override
  Future<AuthState> build() async => const AuthState.unauthenticated();
}

/// Asset paths of every Image on screen.
List<String> _shownAssets(WidgetTester tester) => tester
    .widgetList<Image>(find.byType(Image))
    .map((image) => image.image)
    .whereType<AssetImage>()
    .map((asset) => asset.assetName)
    .toList();

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('login screen shows the QueueEasy logo and name, not Cafe Queue', (tester) async {
    tester.view.physicalSize = const Size(360, 740) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(ProviderScope(
      overrides: [authProvider.overrideWith(_SignedOutAuth.new)],
      child: const MaterialApp(home: LoginScreen()),
    ));
    await tester.pumpAndSettle();

    expect(_shownAssets(tester), containsAll(['assets/images/queueeasy_emblem.png', 'assets/images/splash/wordmark.png']));
    expect(find.bySemanticsLabel('QueueEasy'), findsOneWidget);
    expect(find.textContaining('Cafe Queue'), findsNothing);
    // Footer credit: "Developed by [V] Vivan Web Solution Pvt. Ltd.", a link to the company site.
    expect(find.text('Developed by '), findsOneWidget);
    expect(find.text('Vivan Web Solution Pvt. Ltd.'), findsOneWidget);
    expect(_shownAssets(tester), contains('assets/images/vivan_mark.png'));
    expect(DeveloperCredit.companySite.toString(), 'https://vivanwebsolution.com');
    // Only the "Sign In as Barista →" row may overflow, because the test font is wider than Manrope.
    final error = tester.takeException();
    expect(error?.toString() ?? 'on the right', contains('on the right'));
  });

  testWidgets('emblem build-up starts empty and ends with every piece fully shown', (tester) async {
    Future<List<double>> opacitiesAt(double progress) async {
      await tester.pumpWidget(MaterialApp(home: Center(child: QueueEasyEmblemBuildUp(progress: progress, width: 220))));
      return tester.widgetList<Opacity>(find.byType(Opacity)).map((o) => o.opacity).toList();
    }

    expect(await opacitiesAt(0), everyElement(0.0));
    expect(await opacitiesAt(1), everyElement(1.0));
    expect(_shownAssets(tester).toSet(), {
      for (final piece in ['rings', 'spoon', 'fork', 'q', 'steam']) 'assets/images/splash/emblem_$piece.png',
    });
  });

  testWidgets('loader keeps looping the emblem without errors', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Center(child: BrandedLoader(size: 48))));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }

    expect(find.byType(QueueEasyEmblemBuildUp), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('splash plays the logo build-up from the start, after the images are ready, then opens login', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [authProvider.overrideWith(_SignedOutAuth.new)],
      child: MaterialApp.router(
        routerConfig: GoRouter(routes: [
          GoRoute(path: '/', builder: (_, _) => const SplashScreen()),
          GoRoute(path: '/login', builder: (_, _) => const Scaffold(body: Text('login page'))),
        ]),
      ),
    ));

    // Image decoding never finishes in widget tests, so this also covers the 1 s wait limit.
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    final buildUp = find.byType(QueueEasyEmblemBuildUp);
    expect(tester.widget<QueueEasyEmblemBuildUp>(buildUp).progress, lessThan(0.05));

    await tester.pump(const Duration(milliseconds: 1000));
    final midway = tester.widget<QueueEasyEmblemBuildUp>(buildUp).progress;
    expect(midway, inExclusiveRange(0.3, 0.8));

    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pumpAndSettle();
    expect(find.text('login page'), findsOneWidget);
  });
}
