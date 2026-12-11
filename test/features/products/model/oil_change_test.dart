import 'package:flutter_test/flutter_test.dart';
import 'package:oil/features/products/model/oil_change.dart';

OilLine line({
  String grade = '5W-30',
  String brand = 'Mobil',
  String? name,
  int sizeMl = 4000,
  bool byLiter = false,
  int qty = 1,
}) => (
  brand: brand,
  grade: grade,
  name: name,
  sizeMl: sizeMl,
  byLiter: byLiter,
  qty: qty,
);

void main() {
  group('isEngineOil', () {
    test('a viscosity grade is engine oil', () {
      for (final grade in ['5W-30', '0W-20', '10W-40', '15W-40', '20W-50']) {
        expect(isEngineOil(line(grade: grade)), isTrue, reason: grade);
      }
    });

    test('a product line ending in a digit does not borrow the viscosity', () {
      for (final (brand, grade) in [
        ('Shell', 'HX7 5W-30'),
        ('Shell', 'HX6 5W-30'),
        ('Shell Helix HX8', '5W-30'),
        ('Shell', 'HX7 0W-20'),
        ('Mobil', 'Quartz 9000 5W-40'),
        ('Total', '8100 5W-30'),
      ]) {
        expect(
          isEngineOil(line(brand: brand, grade: grade)),
          isTrue,
          reason: '$brand $grade',
        );
      }
    });

    test('a size typed after the grade does not extend its second number', () {
      expect(
        isEngineOil(line(grade: '5W-30', name: 'Mobil 5W-30 - 4 لتر')),
        isTrue,
      );
      expect(isEngineOil(line(grade: '5W 30 4')), isTrue);
    });

    test('a grade with no SAE number still counts', () {
      expect(isEngineOil(line(grade: 'Helix HX7')), isTrue);
      expect(isEngineOil(line(grade: 'SAE 40')), isTrue);
    });

    test('gear viscosities are not engine oil', () {
      for (final grade in ['75W-90', '80W-90', '85W-140', 'SAE 90']) {
        expect(isEngineOil(line(grade: grade)), isFalse, reason: grade);
      }
    });

    test('a gear, ATF or hydraulic word in the grade or brand is not', () {
      expect(isEngineOil(line(grade: 'ATF Dexron III')), isFalse);
      expect(isEngineOil(line(grade: 'جير 80W')), isFalse);
      expect(isEngineOil(line(grade: 'هيدروليك 46')), isFalse);
      expect(isEngineOil(line(grade: '5W-30', brand: 'Gear King')), isFalse);
    });

    test('antifreeze and coolant words, spaced or not, are not engine oil', () {
      for (final word in [
        'antifreeze',
        'anti-freeze',
        'anti freeze',
        'Anti Freeze',
        'coolant',
        'radiator',
        'انتيفريز',
        'انتي فريز',
        'أنتي فريز',
        'مانع تجمد',
        'مياه رادياتير',
        'مياه ردياتير',
        'سائل تبريد',
        'كولانت',
      ]) {
        expect(
          isEngineOil(line(grade: 'G12', name: word)),
          isFalse,
          reason: word,
        );
        expect(
          isEngineOil(line(grade: '5W-30', brand: word)),
          isFalse,
          reason: word,
        );
      }
    });

    test('transmission words, spaced or not, are not engine oil', () {
      for (final word in [
        'transmission',
        'Automatic Transmission Fluid',
        'transmax',
        'Trans Max',
        'Trans-Max',
        'transaxle',
        'ترانسميشن',
        'ترانس ماكس',
        'ناقل حركة',
      ]) {
        expect(
          isEngineOil(line(grade: 'WS', name: word)),
          isFalse,
          reason: word,
        );
        expect(
          isEngineOil(line(grade: '5W-30', brand: word)),
          isFalse,
          reason: word,
        );
      }
    });

    test('the antifreeze and transmission products sold in 4 L are not', () {
      for (final (brand, grade, name) in [
        ('Prestone', 'G12', 'Antifreeze'),
        ('Prestone', 'G12', 'Anti-Freeze 4 L'),
        ('Toyota', 'WS', 'Automatic Transmission Fluid'),
        ('Castrol', 'Transmax', 'Dex III'),
        ('Castrol', 'Transmax', null),
        ('', 'G12', 'انتي فريز أخضر'),
        ('', 'أحمر', 'مانع تجمد'),
      ]) {
        expect(
          isEngineOil(line(brand: brand, grade: grade, name: name)),
          isFalse,
          reason: '$brand $grade $name',
        );
      }
    });

    test('real engine oils still are', () {
      for (final (brand, grade, name) in [
        ('Mobil', '5W-30', null),
        ('Castrol', '10W-40', null),
        ('Shell Helix', '20W-50', null),
        ('', '15W-40', 'زيت موتور'),
        ('Shell', 'HX7 5W-30', 'Helix'),
        ('Total', 'Quartz 9000 5W-40', null),
      ]) {
        expect(
          isEngineOil(line(brand: brand, grade: grade, name: name)),
          isTrue,
          reason: '$brand $grade $name',
        );
      }
    });

    test(
      'used oil, pieces and filters store no grade, so they never count',
      () {
        expect(
          isEngineOil(line(grade: '', brand: '', name: 'زيت مستعمل')),
          false,
        );
        expect(
          isEngineOil(line(grade: '', brand: '', name: 'فلتر زيت', sizeMl: 0)),
          isFalse,
        );
      },
    );
  });

  group('visitOf', () {
    test('one 4 L container is a visit and names its grade', () {
      final visit = visitOf([line()]);

      expect(visit, isNotNull);
      expect(visit!.grade, '5W-30');
      expect(visit.ml, 4000);
    });

    test('3 L is the smallest visit and 12 L the largest', () {
      expect(visitOf([line(sizeMl: 1000, qty: 2)]), isNull);
      expect(visitOf([line(sizeMl: 1000, qty: 3)]), isNotNull);
      expect(visitOf([line(sizeMl: 4000, qty: 3)]), isNotNull);
      expect(visitOf([line(sizeMl: 4000, qty: 4)]), isNull);
    });

    test('litres sold loose add up like containers', () {
      expect(visitOf([line(byLiter: true, qty: 4000)]), isNotNull);
      expect(visitOf([line(byLiter: true, qty: 1000)]), isNull);
      expect(
        visitOf([line(byLiter: true, qty: 2000), line(sizeMl: 1000)])!.ml,
        3000,
      );
    });

    test('a trade container of 10 L or more is skipped', () {
      expect(visitOf([line(sizeMl: 20000)]), isNull);
      expect(visitOf([line(sizeMl: 10000)]), isNull);
      expect(visitOf([line(sizeMl: 20000), line()])!.ml, 4000);
    });

    test('non-engine lines do not count toward the litres', () {
      expect(
        visitOf([
          line(grade: '80W-90', sizeMl: 4000),
          line(sizeMl: 1000, qty: 2),
        ]),
        isNull,
      );
    });

    test('an antifreeze line beside an engine oil adds no litres', () {
      final visit = visitOf([
        line(),
        line(brand: 'Prestone', grade: 'G12', name: 'Antifreeze'),
      ]);

      expect(visit!.ml, 4000);
      expect(visit.grade, '5W-30');
      expect(
        visitOf([line(brand: 'Prestone', grade: 'G12', name: 'Antifreeze')]),
        isNull,
      );
      expect(
        visitOf([
          line(
            brand: 'Toyota',
            grade: 'WS',
            name: 'Automatic Transmission Fluid',
          ),
        ]),
        isNull,
      );
    });

    test('the grade comes from the line with the most litres', () {
      final visit = visitOf([
        line(grade: '10W-40', sizeMl: 1000, brand: 'Shell'),
        line(grade: '5W-40', sizeMl: 4000),
      ]);

      expect(visit!.grade, '5W-40');
      expect(visit.brand, 'Mobil');
      expect(visit.ml, 5000);
    });

    test('nothing is not a visit', () {
      expect(visitOf(const []), isNull);
    });
  });

  group('intervalMonths', () {
    test('the winter number decides', () {
      expect(intervalMonths('0W-20'), 6);
      expect(intervalMonths('5W-30'), 6);
      expect(intervalMonths('5W-40'), 6);
      expect(intervalMonths('10W-40'), 4);
      expect(intervalMonths('15W-40'), 3);
      expect(intervalMonths('20W-50'), 3);
      expect(intervalMonths('25W-60'), 3);
    });

    test('no SAE number is the middle, four months', () {
      expect(intervalMonths('Helix HX7'), 4);
      expect(intervalMonths(''), 4);
      expect(intervalMonths('SAE 40'), 4);
    });

    test('a product line ending in a digit does not change the months', () {
      expect(intervalMonths('HX7 5W-30'), 6);
      expect(intervalMonths('HX6 5W-30'), 6);
      expect(intervalMonths('Quartz 9000 5W-40'), 6);
      expect(intervalMonths('8100 5W-30'), 6);
      expect(intervalMonths('Helix HX7 15W-40'), 3);
      expect(intervalMonths('Helix HX7 10W-40'), 4);
    });

    test('lower case, spaces and the Arabic digits still read', () {
      expect(intervalMonths('5w 30'), 6);
      expect(intervalMonths('١٥W-٤٠'), 3);
    });
  });

  group('addMonths', () {
    test('adds whole months and keeps the day', () {
      expect(addMonths(DateTime(2026, 6, 15), 6), DateTime(2026, 12, 15));
      expect(addMonths(DateTime(2026, 10, 15), 4), DateTime(2027, 2, 15));
    });

    test('a day past the target month ends on its last day', () {
      expect(addMonths(DateTime(2026, 8, 31), 6), DateTime(2027, 2, 28));
      expect(addMonths(DateTime(2027, 8, 31), 6), DateTime(2028, 2, 29));
      expect(addMonths(DateTime(2026, 11, 30), 3), DateTime(2027, 2, 28));
    });

    test('goes back too, across a year', () {
      expect(addMonths(DateTime(2026, 12, 12), -12), DateTime(2025, 12, 12));
      expect(addMonths(DateTime(2026, 1, 31), -1), DateTime(2025, 12, 31));
      expect(addMonths(DateTime(2026, 3, 31), -13), DateTime(2025, 2, 28));
    });

    test('keeps the time of day across summer time', () {
      expect(
        addMonths(DateTime(2026, 4, 20, 10, 30), 6),
        DateTime(2026, 10, 20, 10, 30),
      );
    });
  });
}
