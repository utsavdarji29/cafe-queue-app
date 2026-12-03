// The Profile tab fits larger phones without scrolling; smaller phones scroll only a little.
import 'package:cafe_queue_app/models/cafe_profile.dart';
import 'package:cafe_queue_app/providers/queue_provider.dart';
import 'package:cafe_queue_app/screens/profile/profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

/// A full cafe profile, so every row shows a real value.
const _profile = CafeProfile(
  id: 1,
  name: 'Brew & Co Cafe',
  slug: 'brew-co',
  phone: '9638923023',
  address: 'CG Road, Ahmedabad',
  plan: 'free',
);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  for (final size in const [Size(393, 852), Size(412, 915)]) {
    testWidgets('no scrolling on ${size.width.toInt()}x${size.height.toInt()}', (tester) async {
      expect(await _measureProfileScroll(tester, size), 0);
    });
  }

  // Before the compact layout these scrolled 197px and 270px.
  for (final size in const [Size(360, 740), Size(375, 667)]) {
    testWidgets('smaller ${size.width.toInt()}x${size.height.toInt()} phone scrolls less than before', (tester) async {
      expect(await _measureProfileScroll(tester, size), lessThan(150));
    });
  }

  testWidgets('every account action is still on the page', (tester) async {
    await _measureProfileScroll(tester, const Size(360, 740));
    for (final label in ['Settings', 'Change Password', 'Sign Out', 'Delete Account']) {
      expect(find.text(label), findsOneWidget);
    }
  });
}

/// Renders the Profile tab on a phone of [size] (with status and gesture bars) and returns how far it can scroll.
Future<double> _measureProfileScroll(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  tester.view.padding = const FakeViewPadding(top: 24 * 3.0, bottom: 16 * 3.0);
  addTearDown(tester.view.reset);

  await tester.pumpWidget(ProviderScope(
    overrides: [profileProvider.overrideWith((ref) async => _profile)],
    child: const MaterialApp(home: ProfileScreen()),
  ));
  await tester.pumpAndSettle();

  return tester.state<ScrollableState>(find.byType(Scrollable).first).position.maxScrollExtent;
}
