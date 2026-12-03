import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skill_gap_radar/data/offers_store.dart';
import 'package:skill_gap_radar/data/session.dart';
import 'package:skill_gap_radar/data/skills_store.dart';
import 'package:skill_gap_radar/pages/home/dashboard_page.dart';
import 'package:skill_gap_radar/theme/app_theme.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    clearAllData();
  });

  group('Offer helpers & store', () {
    test('parseOfferUri normalizes domains and rejects invalid URLs', () {
      expect(
        parseOfferUri('careers.example.com/jobs/1').toString(),
        'https://careers.example.com/jobs/1',
      );
      expect(
        parseOfferUri('http://localhost:8080/apply').toString(),
        'http://localhost:8080/apply',
      );
      expect(parseOfferUri(''), isNull);
      expect(parseOfferUri('not a url'), isNull);
      expect(parseOfferUri('ftp://example.com/file'), isNull);
    });

    test('applyToOffer and setOfferStatus update status, note, and appliedAt', () async {
      final initial = offers.value.first;
      expect(initial.status, 'saved');
      expect(initial.appliedAt, isNull);

      await applyToOffer(
        initial,
        url: 'jobs.example.com/123',
        note: 'Sent CV via portal',
      );

      final updated = offers.value.first;
      expect(updated.status, 'applied');
      expect(updated.url, 'https://jobs.example.com/123');
      expect(updated.note, 'Sent CV via portal');
      expect(updated.appliedAt, isNotNull);

      await setOfferStatus(updated, 'interview');
      expect(offers.value.first.status, 'interview');
      expect(offers.value.first.appliedAt, isNotNull);

      await setOfferStatus(offers.value.first, 'saved');
      expect(offers.value.first.status, 'saved');
      expect(offers.value.first.appliedAt, isNull);
    });

    test('matchScore accounts for skill levels', () {
      addSkill('Flutter', 1); // beginner -> 0.5
      addSkill('Dart', 3); // advanced -> 1.0
      const offer = Offer('Mobile Dev', 'Acme', ['Flutter', 'Dart', 'Git']);
      // (0.5 + 1.0 + 0) / 3 = 50%
      expect(matchScore(offer, mySkills.value), 50);
    });
  });

  group('DashboardPage Apply & Search flow', () {
    Widget buildApp() => MaterialApp(
          theme: AppTheme.dark,
          home: const Scaffold(body: SafeArea(child: DashboardPage())),
        );

    testWidgets('renders offers without layout overflow and filters by search',
        (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Data Analyst Intern'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(find.text('Data Analyst Intern'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byType(TextField),
        -300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(
        find.byType(TextField),
        'Flutter',
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Flutter Developer'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Flutter Developer'), findsOneWidget);
      expect(find.text('Data Analyst Intern'), findsNothing);
    });

    testWidgets('tapping Apply opens sheet and marks offer as applied',
        (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Data Analyst Intern'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Apply').first);
      await tester.tap(find.text('Apply').first);
      await tester.pumpAndSettle();

      expect(find.text('Apply to offer'), findsOneWidget);
      expect(find.text('Mark as applied'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Offer link (optional)'),
        'company-a.com/careers/data-intern',
      );
      await tester.pumpAndSettle();

      expect(find.text('Open offer link in browser'), findsOneWidget);
      expect(find.text('Confirm & mark as applied'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Application note (optional)'),
        'Applied with updated CV',
      );
      await tester.tap(find.text('Confirm & mark as applied'));
      await tester.pumpAndSettle();

      expect(find.text('Apply to offer'), findsNothing);
      expect(find.text('Applied'), findsOneWidget);
      expect(find.text('Applied with updated CV'), findsOneWidget);
      expect(offers.value.first.status, 'applied');
      expect(offers.value.first.url, 'https://company-a.com/careers/data-intern');
    });
  });
}
