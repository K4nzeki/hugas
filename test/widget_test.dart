import 'package:flutter_test/flutter_test.dart';
import 'package:hugas/models/sibling.dart';
import 'package:hugas/models/wash.dart';
import 'package:hugas/services/app_store.dart';

void main() {
  group('Turn Calculation & AppStore Tests', () {
    test('computeNextSibling selects sibling with fewest confirmed washes', () {
      final store = AppStore();
      final now = DateTime.now();

      final s1 = Sibling(id: '1', familyId: 'fam1', name: 'Eldest', ageOrder: 1, startingTotal: 0, isAway: false, createdAt: now);
      final s2 = Sibling(id: '2', familyId: 'fam1', name: 'Middle', ageOrder: 2, startingTotal: 0, isAway: false, createdAt: now);
      final s3 = Sibling(id: '3', familyId: 'fam1', name: 'Youngest', ageOrder: 3, startingTotal: 0, isAway: false, createdAt: now);

      store.siblings = [s1, s2, s3];
      store.washes = [
        Wash(id: 'w1', familyId: 'fam1', washerId: '1', loggedAt: now.subtract(const Duration(hours: 2)), status: 'confirmed', createdAt: now),
        Wash(id: 'w2', familyId: 'fam1', washerId: '2', loggedAt: now.subtract(const Duration(hours: 1)), status: 'confirmed', createdAt: now),
      ];

      // S3 has 0 washes, so S3 is next
      expect(store.nextSibling?.id, equals('3'));
    });

    test('computeNextSibling skips away siblings', () {
      final store = AppStore();
      final now = DateTime.now();

      final s1 = Sibling(id: '1', familyId: 'fam1', name: 'Eldest', ageOrder: 1, startingTotal: 0, isAway: true, createdAt: now);
      final s2 = Sibling(id: '2', familyId: 'fam1', name: 'Middle', ageOrder: 2, startingTotal: 0, isAway: false, createdAt: now);

      store.siblings = [s1, s2];
      store.washes = [];

      // S1 is away, so next sibling is S2
      expect(store.nextSibling?.id, equals('2'));
    });

    test('startOfWeek returns Monday 00:00:00 local time', () {
      final store = AppStore();
      final mondayStart = store.startOfWeek;

      expect(mondayStart.weekday, equals(DateTime.monday));
      expect(mondayStart.hour, equals(0));
      expect(mondayStart.minute, equals(0));
      expect(mondayStart.second, equals(0));
    });
  });
}
