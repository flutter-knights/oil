import 'package:flutter_test/flutter_test.dart';
import 'package:oil/features/products/model/oil_change.dart';

OilLine line({
  String grade = '5W-30',
  String brand = 'Mobil',
  String? name,
  int sizeMl = 4000,
  bool byLiter = false,
  int qty = 1,
  bool usedOil = false,
}) => (
  brand: brand,
  grade: grade,
  name: name,
  sizeMl: sizeMl,
  byLiter: byLiter,
  qty: qty,
  usedOil: usedOil,
);

void main() {
  group('isEngineOil', () {
    test('a viscosity grade is engine oil', () {
      for (final grade in ['5W-30', '0W-20', '10W-40', '15W-40', '20W-50']) {
        expect(isEngineOil(line(grade: grade)), isTrue, reason: grade);
      }
    });

    test('any grade counts, with a W or without one', () {
      for (final grade in [
        'Helix HX7',
        'SAE 40',
        '20-50',
        '20/50',
        '5 30',
        '40',
        'سوبر',
      ]) {
        expect(isEngineOil(line(grade: grade)), isTrue, reason: grade);
      }
    });

    test('a gear grade is gear oil, not engine oil', () {
      for (final grade in [
        '75W-90',
        '80W-90',
        '85W-140',
        'SAE 90',
        '80-90',
        '140',
        'GL-5 75W-90',
      ]) {
        expect(isGearOil(line(grade: grade)), isTrue, reason: grade);
        expect(isEngineOil(line(grade: grade)), isFalse, reason: grade);
      }
    });

    test('a gearbox word makes gear oil', () {
      expect(isGearOil(line(grade: 'ATF Dexron III')), isTrue);
      expect(isGearOil(line(grade: 'جير 80W')), isTrue);
      expect(isGearOil(line(brand: 'Gear King', grade: '5W-30')), isTrue);
      expect(isGearOil(line(grade: '', brand: '', name: 'زيت فتيس')), isTrue);
    });

    test('other fluids with a gear-range number are neither', () {
      for (final (brand, grade, name) in [
        ('', 'ISO 100', 'هيدروليك'),
        ('', 'EP 220', 'Grease'),
        ('Prestone', 'G12', 'Antifreeze'),
      ]) {
        final fluid = line(brand: brand, grade: grade, name: name);
        expect(isGearOil(fluid), isFalse, reason: '$brand $grade $name');
        expect(isEngineOil(fluid), isFalse, reason: '$brand $grade $name');
      }
    });

    test('ISO VG, compressor and industrial oils are neither', () {
      for (final (grade, name) in [
        ('ISO 100', null),
        ('VG 220', null),
        ('ISO VG 68', null),
        ('100', 'Compressor Oil'),
        ('150', 'زيت كمبروسر'),
        ('220', 'Industrial'),
        ('90', 'زيت صناعي'),
      ]) {
        final fluid = line(brand: '', grade: grade, name: name, sizeMl: 20000);
        expect(isGearOil(fluid), isFalse, reason: '$grade $name');
        expect(isEngineOil(fluid), isFalse, reason: '$grade $name');
        expect(visitOf([fluid], kind: OilKind.gearbox), isNull);
      }
      expect(isGearOil(line(grade: '75W-90')), isTrue);
      expect(
        isGearOil(line(brand: 'Castrol', grade: 'Syntrax 75W-90')),
        isTrue,
      );
    });

    test('an engine product line number is not a gear grade', () {
      for (final (brand, grade) in [
        ('Total', 'Quartz 9000 5W-40'),
        ('Motul', '300V 5W-40'),
      ]) {
        expect(isEngineOil(line(brand: brand, grade: grade)), isTrue);
        expect(isGearOil(line(brand: brand, grade: grade)), isFalse);
      }
    });

    test('an engine grade with an approval code is engine oil', () {
      for (final grade in ['5W-30 MB 229.5', '5W-30 B71 2290']) {
        expect(isEngineOil(line(grade: grade)), isTrue, reason: grade);
        expect(isGearOil(line(grade: grade)), isFalse, reason: grade);
      }
    });

    test('a winter number from 70 or a bare number from 70 to 250 is gear', () {
      for (final (grade, gear) in [
        ('70W-90', true),
        ('69W-90', false),
        ('SAE 70', true),
        ('SAE 69', false),
        ('SAE 250', true),
        ('SAE 251', false),
        ('٨٠W-٩٠', true),
      ]) {
        expect(isGearOil(line(grade: grade)), gear, reason: grade);
        expect(isEngineOil(line(grade: grade)), !gear, reason: grade);
      }
    });

    test('power-steering fluid is neither, ATF or not', () {
      for (final (grade, name) in [
        ('Dexron II ATF', 'باور'),
        ('ATF', 'Power Steering'),
        ('Dexron III', 'زيت دركسيون'),
        ('ATF', 'دريكسيون'),
      ]) {
        final fluid = line(grade: grade, name: name, sizeMl: 1000);
        expect(isGearOil(fluid), isFalse, reason: '$grade $name');
        expect(isEngineOil(fluid), isFalse, reason: '$grade $name');
        expect(visitOf([fluid], kind: OilKind.gearbox), isNull);
      }
    });

    test('pieces and used oil are never gear oil', () {
      expect(
        isGearOil(line(grade: '', brand: '', name: 'فلتر فتيس', sizeMl: 0)),
        isFalse,
      );
    });

    test('an older used product, its size kept, is neither kind', () {
      for (final (grade, name) in [
        ('', 'زيت فتيس مستعمل'),
        ('80W-90', 'هالك'),
        ('20W-50', 'زيت موتور مستعمل'),
      ]) {
        final used = line(
          brand: '',
          grade: grade,
          name: name,
          sizeMl: 20000,
          usedOil: true,
        );
        expect(isGearOil(used), isFalse, reason: '$grade $name');
        expect(isEngineOil(used), isFalse, reason: '$grade $name');
        expect(visitsOf([used]), isEmpty, reason: '$grade $name');
      }
    });

    test('a gear, ATF or hydraulic word in the grade or brand is not', () {
      expect(isEngineOil(line(grade: 'ATF Dexron III')), isFalse);
      expect(isEngineOil(line(grade: 'جير 80W')), isFalse);
      expect(isEngineOil(line(grade: '80W-90', brand: 'Gear King')), isFalse);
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

    test('an engine visit is 2 L or more, with no upper limit', () {
      expect(visitOf([line(sizeMl: 1000)]), isNull);
      expect(visitOf([line(sizeMl: 1000, qty: 2)])!.ml, 2000);
      expect(visitOf([line(sizeMl: 4000, qty: 10)])!.ml, 40000);
      expect(visitOf([line(byLiter: true, qty: 1000)]), isNull);
      expect(visitOf([line(byLiter: true, qty: 2000)])!.ml, 2000);
    });

    test('litres sold loose add up like containers', () {
      expect(visitOf([line(byLiter: true, qty: 4000)]), isNotNull);
      expect(visitOf([line(byLiter: true, qty: 1000)]), isNull);
      expect(
        visitOf([line(byLiter: true, qty: 2000), line(sizeMl: 1000)])!.ml,
        3000,
      );
    });

    test('a drum counts toward the visit', () {
      expect(visitOf([line(sizeMl: 20000), line()])!.ml, 24000);
    });

    test('a gearbox visit is gear lines from 1 L, with no upper limit', () {
      OilVisit? gearbox(List<OilLine> lines) =>
          visitOf(lines, kind: OilKind.gearbox);

      expect(gearbox([line(grade: '80W-90', sizeMl: 1000)])!.ml, 1000);
      expect(gearbox([line(grade: '80W-90', byLiter: true, qty: 500)]), isNull);
      expect(
        gearbox([line(grade: '80W-90', sizeMl: 1000, qty: 12)])!.ml,
        12000,
      );
      expect(gearbox([line()]), isNull);
    });

    test('gear lines add no engine litres', () {
      expect(visitOf([line(grade: '80W-90', sizeMl: 1000, qty: 3)]), isNull);
    });

    test('non-engine lines do not count toward the litres', () {
      expect(
        visitOf([
          line(grade: 'ATF Dexron III', sizeMl: 4000),
          line(sizeMl: 1000),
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

  group('visitsOf', () {
    test('lists engine before gearbox', () {
      final visits = visitsOf([
        line(grade: '80W-90', sizeMl: 1000, qty: 3),
        line(),
      ]);

      expect(visits.keys.toList(), [OilKind.engine, OilKind.gearbox]);
      expect(visits[OilKind.engine]!.ml, 4000);
      expect(visits[OilKind.gearbox]!.ml, 3000);
    });

    test('holds only the kinds the lines make', () {
      expect(visitsOf([line()]).keys, [OilKind.engine]);
      expect(visitsOf([line(grade: '80W-90', sizeMl: 1000)]).keys, [
        OilKind.gearbox,
      ]);
      expect(visitsOf(const []), isEmpty);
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

  group('intervalMonths for a gearbox', () {
    test('is always a year', () {
      expect(intervalMonths('80W-90', kind: OilKind.gearbox), 12);
      expect(intervalMonths('', kind: OilKind.gearbox), 12);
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
