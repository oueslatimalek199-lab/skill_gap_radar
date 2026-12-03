import 'package:flutter_test/flutter_test.dart';
import 'package:skill_gap_radar/data/offers_store.dart';
import 'package:skill_gap_radar/data/skills_store.dart';

void main() {
  setUp(() {
    // Guests never call the API, so these tests run fully offline.
    clearSkills();
    offers.value = List.of(sampleOffers);
  });

  group('extractSkills', () {
    test('finds known skills as whole words', () {
      final found = extractSkills(
        'We need SQL, Python and Power BI. Knowledge of Docker is a plus.',
      );
      expect(found, containsAll(['SQL', 'Python', 'Power BI', 'Docker']));
    });

    test('does not mistake JavaScript for Java', () {
      expect(extractSkills('Experienced in JavaScript'), ['JavaScript']);
    });

    test('is case-insensitive and handles Node.js', () {
      expect(extractSkills('git and NODE.JS'), containsAll(['Git', 'Node.js']));
    });

    test('returns nothing when no skill is mentioned', () {
      expect(extractSkills('Friendly team, great coffee.'), isEmpty);
    });
  });

  group('matchScore', () {
    const offer = Offer('Dev', 'Acme', ['SQL', 'Python', 'Git', 'Docker']);

    test('is 0 without skills', () {
      expect(matchScore(offer, const []), 0);
    });

    test('counts matched skills at intermediate level fully', () {
      addSkill('SQL');
      addSkill('Python');
      expect(matchScore(offer, mySkills.value), 50);
    });

    test('counts a beginner skill as half', () {
      addSkill('SQL');
      addSkill('Python');
      setSkillLevel('SQL', 1);
      // (0.5 + 1) / 4 = 37.5 -> 38
      expect(matchScore(offer, mySkills.value), 38);
    });

    test('an advanced skill does not score above 100% of a requirement', () {
      addSkill('SQL', 3);
      expect(matchScore(offer, mySkills.value), 25);
    });

    test('is 100 when every skill is covered', () {
      for (final s in offer.required) {
        addSkill(s);
      }
      expect(matchScore(offer, mySkills.value), 100);
    });

    test('skill names are matched ignoring case', () {
      addSkill('sql');
      expect(hasSkill(mySkills.value, 'SQL'), isTrue);
    });
  });

  group('dashboard maths', () {
    const a = Offer('A', 'x', ['SQL', 'Python']);
    const b = Offer('B', 'y', ['Git', 'Docker']);

    test('averageScore is the mean of the offer scores', () {
      addSkill('SQL');
      addSkill('Python');
      expect(averageScore(const [a, b], mySkills.value), 50);
    });

    test('averageScore of no offers is 0', () {
      expect(averageScore(const [], mySkills.value), 0);
    });

    test('topMissing lists the most demanded missing skills first', () {
      addSkill('SQL');
      const list = [
        Offer('1', 'x', ['SQL', 'Git']),
        Offer('2', 'x', ['Git', 'Docker']),
        Offer('3', 'x', ['Git']),
      ];
      final missing = topMissing(list, mySkills.value);
      expect(missing.first.key, 'Git');
      expect(missing.first.value, 3);
      expect(missing.map((e) => e.key), isNot(contains('SQL')));
    });

    test('demand counts how many offers require each skill', () {
      final d = demand(const [a, b, a]);
      expect(d['SQL'], 2);
      expect(d['Git'], 1);
    });
  });

  group('Offer', () {
    test('survives a JSON round trip', () {
      final o = Offer(
        'Dev',
        'Acme',
        const ['SQL'],
        id: '1',
        url: 'https://example.com',
        status: 'applied',
        appliedAt: DateTime.utc(2026, 5, 1),
      );
      final back = Offer.fromJson({...o.toJson(), 'id': '1', 'appliedAt': '2026-05-01T00:00:00.000Z'});
      expect(back.title, 'Dev');
      expect(back.url, 'https://example.com');
      expect(back.status, 'applied');
      expect(back.appliedAt, isNotNull);
    });

    test('copyWith keeps the other fields', () {
      const o = Offer('Dev', 'Acme', ['SQL'], url: 'https://example.com');
      final c = o.copyWith(status: 'applied');
      expect(c.status, 'applied');
      expect(c.url, 'https://example.com');
      expect(c.title, 'Dev');
    });
  });

  group('offer actions (guest)', () {
    test('setOfferStatus updates the status and sets the applied date', () async {
      final o = offers.value.first;
      await setOfferStatus(o, 'applied');
      final updated = offers.value.first;
      expect(updated.status, 'applied');
      expect(updated.appliedAt, isNotNull);
    });

    test('removeOffer takes the offer off the list', () async {
      final before = offers.value.length;
      await removeOffer(offers.value.first);
      expect(offers.value.length, before - 1);
    });

    test('addOffer puts the new offer first', () async {
      await addOffer(const Offer('New', 'Co', ['Git']));
      expect(offers.value.first.title, 'New');
    });
  });
}
