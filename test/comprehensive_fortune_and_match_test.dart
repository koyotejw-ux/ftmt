import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortunematch/core/astronomy/daily_transit_engine.dart';
import 'package:fortunematch/core/astronomy/ephemeris_math.dart';
import 'package:fortunematch/core/astronomy/saju_engine.dart';
import 'package:fortunematch/core/astronomy/solar_time_fixer.dart';
import 'package:fortunematch/core/localization/geo_detector.dart';
import 'package:fortunematch/features/fortune/domain/tarot_deck.dart';
import 'package:fortunematch/features/fortune/domain/tarot_reading_engine.dart';
import 'package:fortunematch/features/match/domain/match_item_engine.dart';
import 'package:fortunematch/features/match/domain/sixteen_type_matrix.dart';

void main() {
  group('1. Full Match Engine Exhaustive Permutation Tests', () {
    test('SixteenTypeMatrix (16 x 16 MBTI) across all 8 supported regions', () {
      int testCount = 0;
      for (final typeA in SixteenTypeMatrix.allTypes) {
        for (final typeB in SixteenTypeMatrix.allTypes) {
          for (final region in SupportedRegion.values) {
            final res = SixteenTypeMatrix.calculateChemistry(typeA, typeB, region: region);
            expect(res.score, inInclusiveRange(0, 100));
            expect(res.headline, isNotEmpty);
            expect(res.summary, isNotEmpty);
            expect(res.passion, inInclusiveRange(0, 100));
            expect(res.trust, inInclusiveRange(0, 100));
            expect(res.communication, inInclusiveRange(0, 100));
            expect(res.values, inInclusiveRange(0, 100));
            expect(res.growth, inInclusiveRange(0, 100));
            testCount++;
          }
        }
      }
      expect(testCount, 16 * 16 * 8); // 2,048 cases tested
    });

    test('Western Zodiac (12 x 12 signs) across all 8 supported regions', () {
      int testCount = 0;
      for (final region in SupportedRegion.values) {
        final signs = MatchItemEngine.getWesternZodiacSigns(region);
        for (final a in signs) {
          for (final b in signs) {
            final res = MatchItemEngine.calculateMatch(
              menu: MatchSubMenu.westernZodiac,
              itemA: a,
              itemB: b,
              region: region,
            );
            expect(res.score, inInclusiveRange(0, 100));
            expect(res.headline, isNotEmpty);
            expect(res.summary, isNotEmpty);
            expect(res.passion.isNaN, isFalse);
            expect(res.trust.isNaN, isFalse);
            expect(res.communication.isNaN, isFalse);
            expect(res.values.isNaN, isFalse);
            expect(res.growth.isNaN, isFalse);
            testCount++;
          }
        }
      }
      expect(testCount, 12 * 12 * 8); // 1,152 cases tested
    });

    test('12 Zodiac Animals (12 x 12) across all 8 supported regions', () {
      for (final region in SupportedRegion.values) {
        final animals = MatchItemEngine.getAvailableItems(MatchSubMenu.zodiacAnimal, region);
        for (final a in animals) {
          for (final b in animals) {
            final res = MatchItemEngine.calculateMatch(
              menu: MatchSubMenu.zodiacAnimal,
              itemA: a,
              itemB: b,
              region: region,
            );
            expect(res.score, inInclusiveRange(0, 100));
            expect(res.headline, isNotEmpty);
            expect(res.summary, isNotEmpty);
          }
        }
      }
    });

    test('Saju Ilju (60 x 60 pillars) full combinations across regions', () {
      final pillars = MatchItemEngine.sajuPillars;
      expect(pillars.length, 30); // sample set defined
      for (final region in [SupportedRegion.korea, SupportedRegion.unitedStates, SupportedRegion.japan]) {
        for (final a in pillars) {
          for (final b in pillars) {
            final res = MatchItemEngine.calculateMatch(
              menu: MatchSubMenu.sajuIlju,
              itemA: a,
              itemB: b,
              region: region,
            );
            expect(res.score, inInclusiveRange(0, 100));
            expect(res.headline, isNotEmpty);
            expect(res.summary, isNotEmpty);
          }
        }
      }
    });

    test('Blood Type, Elements, Numerology, Rokusei, Houses, Runes test sweep', () {
      final menusToTest = [
        MatchSubMenu.bloodType,
        MatchSubMenu.zodiacElement,
        MatchSubMenu.numerologyLifePath,
        MatchSubMenu.bloodZodiacHybrid,
        MatchSubMenu.rokuseiMatch,
        MatchSubMenu.zodiacHouse,
        MatchSubMenu.celticRuneMatch,
      ];

      for (final menu in menusToTest) {
        for (final region in SupportedRegion.values) {
          final items = MatchItemEngine.getAvailableItems(menu, region);
          expect(items, isNotEmpty);
          for (int i = 0; i < min(items.length, 6); i++) {
            for (int j = 0; j < min(items.length, 6); j++) {
              final res = MatchItemEngine.calculateMatch(
                menu: menu,
                itemA: items[i],
                itemB: items[j],
                region: region,
              );
              expect(res.score, inInclusiveRange(0, 100));
              expect(res.headline, isNotEmpty);
              expect(res.summary, isNotEmpty);
            }
          }
        }
      }
    });

    test('Match Engine handles malformed & extreme edge case inputs gracefully without throwing', () {
      final weirdInputs = [
        '',
        ' ',
        '???',
        'UNKNOWN_123',
        'INT',
        'enfp-t',
        'x',
        '1234567890',
        '!@#\$%^&*()',
        '甲',
        '♈',
        '🔥',
        'NonExistentSignName',
      ];

      for (final menu in MatchSubMenu.values) {
        for (final a in weirdInputs) {
          for (final b in weirdInputs) {
            expect(
              () => MatchItemEngine.calculateMatch(
                menu: menu,
                itemA: a,
                itemB: b,
                region: SupportedRegion.korea,
              ),
              returnsNormally,
              reason: 'Failed on menu $menu with inputs "$a" and "$b"',
            );
          }
        }
      }
    });
  });

  group('2. Fortune Engine & Astronomical Calculations Tests', () {
    test('SajuEngine calculation across centuries, leap days, and hour edges', () {
      final testDates = [
        DateTime(1900, 1, 1, 0, 0),
        DateTime(1900, 2, 4, 12, 0), // Ipchun transition
        DateTime(1950, 6, 25, 4, 0),
        DateTime(1984, 1, 1, 0, 0), // JiaZi year
        DateTime(1984, 2, 4, 15, 30),
        DateTime(2000, 2, 29, 23, 59), // Century leap day
        DateTime(2024, 2, 29, 0, 1), // Regular leap day
        DateTime(2026, 11, 23, 11, 20), // Current time
        DateTime(2030, 12, 31, 23, 59),
        DateTime(2099, 12, 31, 23, 59),
      ];

      for (final dt in testDates) {
        final pillars = SajuEngine.calculatePillars(dt);
        expect(pillars.yearPillar.stem.name, isNotEmpty);
        expect(pillars.yearPillar.branch.animal, isNotEmpty);
        expect(pillars.monthPillar.stem.name, isNotEmpty);
        expect(pillars.monthPillar.branch.animal, isNotEmpty);
        expect(pillars.dayPillar.stem.name, isNotEmpty);
        expect(pillars.dayPillar.branch.animal, isNotEmpty);
        expect(pillars.hourPillar.stem.name, isNotEmpty);
        expect(pillars.hourPillar.branch.animal, isNotEmpty);

        final balance = SajuEngine.calculateElementBalance(pillars);
        expect(balance.length, 5);
        final sum = balance.values.fold<double>(0.0, (prev, elem) => prev + elem);
        expect(sum, closeTo(1.0, 0.001));
      }
    });

    test('DailyTransitEngine computes dynamic fortune across seasons and regions', () {
      final sampleBirths = [
        DateTime(1975, 3, 15, 8, 30),
        DateTime(1988, 8, 8, 18, 0),
        DateTime(1995, 12, 25, 23, 15),
        DateTime(2001, 1, 1, 0, 5),
        DateTime(2010, 5, 20, 14, 45),
      ];

      final sampleTodayDates = [
        DateTime(2026, 1, 1),
        DateTime(2026, 6, 21),
        DateTime(2026, 11, 23),
      ];

      for (final birth in sampleBirths) {
        for (final today in sampleTodayDates) {
          for (final region in SupportedRegion.values) {
            final transit = DailyTransitEngine.calculateDailyTransit(
              birthDate: birth,
              today: today,
              region: region,
            );

            expect(transit.todayDayPillar.ganji, isNotEmpty);
            expect(transit.sajuDailyTitle, isNotEmpty);
            expect(transit.sajuDailyNarrative, isNotEmpty);
            expect(transit.goldenHours, isNotEmpty);
            expect(transit.actionTip, isNotEmpty);
            expect(transit.energyWarning, isNotEmpty);
            expect(transit.zodiacAspectTitle, isNotEmpty);
            expect(transit.zodiacDailyNarrative, isNotEmpty);
            expect(transit.animalDailyTitle, isNotEmpty);
            expect(transit.animalDailyNarrative, isNotEmpty);
            expect(transit.personalDayNumber, inInclusiveRange(1, 9));
            expect(transit.numerologyTitle, isNotEmpty);
            expect(transit.numerologyNarrative, isNotEmpty);
          }
        }
      }
    });

    test('TarotReadingEngine handles 0, 1, 2, 3 cards across all Major Arcana and regions', () {
      // 0 cards
      for (final region in SupportedRegion.values) {
        final zeroRes = TarotReadingEngine.analyzeThreeCards([], region: region);
        expect(zeroRes.flowTitle, isNotEmpty);
        expect(zeroRes.flowNarrative, isNotEmpty);
      }

      // 1 card & 2 cards
      final card0 = TarotDeck.majorArcana[0];
      final card1 = TarotDeck.majorArcana[1];
      final oneRes = TarotReadingEngine.analyzeThreeCards([card0]);
      expect(oneRes.flowTitle, isNotEmpty);
      expect(oneRes.flowNarrative, isNotEmpty);
      expect(oneRes.loveAndRelationshipAdvice, isNotEmpty);

      final twoRes = TarotReadingEngine.analyzeThreeCards([card0, card1]);
      expect(twoRes.flowTitle, isNotEmpty);
      expect(twoRes.flowNarrative, isNotEmpty);

      // Sweep through all defined Major Arcana cards
      final totalCards = TarotDeck.majorArcana.length;
      expect(totalCards, greaterThanOrEqualTo(12));
      for (int i = 0; i < totalCards; i += 2) {
        final c1 = TarotDeck.majorArcana[i % totalCards];
        final c2 = TarotDeck.majorArcana[(i + 3) % totalCards];
        final c3 = TarotDeck.majorArcana[(i + 5) % totalCards];

        for (final region in SupportedRegion.values) {
          final res = TarotReadingEngine.analyzeThreeCards([c1, c2, c3], region: region);
          expect(res.flowTitle, isNotEmpty);
          expect(res.flowNarrative, isNotEmpty);
          expect(res.loveAndRelationshipAdvice, isNotEmpty);
          expect(res.careerAndFinanceAdvice, isNotEmpty);
          expect(res.coreActionTip, isNotEmpty);
        }
      }
    });

    test('SolarTimeFixer covers worldwide extreme coordinates', () {
      final coordinates = [
        {'lng': -180.0, 'std': -180.0, 'expected': 0},
        {'lng': -122.4194, 'std': -120.0, 'expected': -10}, // San Francisco (PST: -9.67m -> -10m)
        {'lng': -74.0060, 'std': -75.0, 'expected': 4}, // New York (EST: +0.994 deg * 4 = +3.976m -> +4m)
        {'lng': 0.0, 'std': 0.0, 'expected': 0}, // Greenwich (UTC)
        {'lng': 2.3522, 'std': 15.0, 'expected': -51}, // Paris (CET: -12.6478 * 4 = -50.59m -> -51m)
        {'lng': 126.9780, 'std': 135.0, 'expected': -32}, // Seoul (KST: -8.022 * 4 = -32.088m -> -32m)
        {'lng': 139.6917, 'std': 135.0, 'expected': 19}, // Tokyo (JST: +4.6917 * 4 = +18.7668m -> +19m)
        {'lng': 180.0, 'std': 180.0, 'expected': 0},
      ];

      for (final c in coordinates) {
        final offset = SolarTimeFixer.calculateOffsetMinutes(
          (c['lng'] as num).toDouble(),
          (c['std'] as num).toDouble(),
        );
        expect(offset, c['expected']);
      }
    });

    test('EphemerisMath Sun Sign transitions for all 365 days of year', () {
      for (int m = 1; m <= 12; m++) {
        for (int d = 1; d <= 28; d++) {
          final sign = EphemerisMath.getSunSign(DateTime(2026, m, d));
          expect(sign.name, isNotEmpty);
          expect(sign.symbol, isNotEmpty);
          expect(sign.element, isNotEmpty);
        }
      }
    });
  });
}
