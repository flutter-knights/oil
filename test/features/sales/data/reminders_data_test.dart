import 'package:drift/drift.dart' show BooleanExpressionOperators, Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/products/data/products_local_data_source.dart';
import 'package:oil/features/products/model/oil_change.dart';
import 'package:oil/features/products/model/product.dart';
import 'package:oil/features/products/model/product_draft.dart';
import 'package:oil/features/products/model/sale_mode.dart';
import 'package:oil/features/sales/data/sales_local_data_source.dart';
import 'package:oil/features/sales/data/sales_repository.dart';
import 'package:oil/features/sales/model/reminder.dart';
import 'package:oil/features/sales/model/sale_line.dart';
import 'package:oil/features/sales/view_model/reminders_cubit.dart';

import '../../../support/products.dart';
import '../../../support/sales.dart';

void main() {
  late AppDatabase db;
  late SalesLocalDataSource source;
  late Product mobil;
  late Product gear;
  late int customer;

  const plate = 'ق ط ر 1234';
  const otherPlate = 'ن ص ق 7310';
  final due = DateTime(2026, 7, 10);
  final later = DateTime(2026, 8, 10);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    source = SalesLocalDataSource(db: db);
    final products = ProductsLocalDataSource(db: db);
    await products.add(sampleDraft());
    mobil = (await products.getAll()).single;
    final gearId = await products.add(
      sampleDraft(grade: '80W-90', sizeMl: 1000),
    );
    gear = (await products.getAll()).singleWhere(
      (product) => product.id == gearId,
    );
    customer = await db
        .into(db.customers)
        .insert(CustomersCompanion.insert(name: 'أحمد سعيد'));
  });
  tearDown(() => db.close());

  Future<Product> stock(ProductDraft draft) async {
    final products = ProductsLocalDataSource(db: db);
    final id = await products.add(draft);
    return (await products.getAll()).singleWhere((product) => product.id == id);
  }

  SaleLine gearLine() => sampleLine(product: gear, qty: 3);

  Future<int> sell({
    String? plate,
    DateTime? remindOn,
    DateTime? gearboxOn,
    SaleLine? line,
    List<SaleLine>? lines,
    String? phone,
    DateTime? soldAt,
    int? customerId,
  }) => source.add(
    sampleSaleDraft(
      customerId: customerId ?? customer,
      customerName: 'أحمد سعيد',
      phone: phone,
      isDebt: plate != null,
      plate: plate,
      lines: lines ?? [line ?? sampleLine(product: mobil)],
      soldAt: soldAt,
      remindOn: remindOn,
      gearboxOn: gearboxOn,
    ),
  );

  Future<List<(int, String)>> uncleared() async => [
    for (final row in await db.select(db.reminders).get())
      if (row.clearedBy == null) (row.saleId!, row.kind),
  ];

  Future<ReminderRow> storedKind(int saleId, OilKind kind) =>
      (db.select(db.reminders)..where(
            (row) => row.saleId.equals(saleId) & row.kind.equals(kind.name),
          ))
          .getSingle();

  Future<List<int>> unclearedSaleIds() async => [
    for (final row in await db.select(db.reminders).get())
      if (row.clearedBy == null) row.saleId!,
  ]..sort();

  Future<ReminderRow> storedFor(int saleId) => (db.select(
    db.reminders,
  )..where((row) => row.saleId.equals(saleId))).getSingle();

  Future<List<Reminder>> streamed() =>
      source.watchReminders(sentSince: DateTime(2000)).first;

  Future<int> reminderOf(int saleId, [OilKind kind = OilKind.engine]) async =>
      (await storedKind(saleId, kind)).id;

  Future<ReminderRow> byId(int id) =>
      (db.select(db.reminders)..where((row) => row.id.equals(id))).getSingle();

  Future<List<int>> liveIds() async => [
    for (final row in await db.select(db.reminders).get())
      if (row.clearedBy == null && row.replacedBy == null) row.id,
  ]..sort();

  Future<int> ownOil({
    String? plate = 'ق ط ر 1234',
    OilKind kind = OilKind.engine,
    int? customerId,
    String? phone,
    DateTime? changedOn,
    DateTime? remindOn,
  }) => source.addReminder(
    sampleReminderDraft(
      customerId: customerId ?? customer,
      phone: phone,
      plate: plate,
      kind: kind,
      changedOn: changedOn,
      remindOn: remindOn ?? due,
    ),
  );

  Future<int> newCustomer(String name) =>
      db.into(db.customers).insert(CustomersCompanion.insert(name: name));

  Future<void> givePhone(String phone) =>
      (db.update(db.customers)..where((row) => row.id.equals(customer))).write(
        CustomersCompanion(phone: Value(phone)),
      );

  Future<String?> phoneOnFile() async =>
      (await db.select(db.customers).getSingle()).phone;

  group('writing with the sale', () {
    test('a sale with a day writes one reminder', () async {
      final id = await sell(plate: plate, remindOn: due);

      final row = await db.select(db.reminders).getSingle();
      expect((row.saleId, row.remindOn, row.sentAt), (id, due, null));
    });

    test('an oil change without a day writes none', () async {
      await sell(plate: plate);

      expect(await db.select(db.reminders).get(), isEmpty);
    });

    test(
      'a sale that is not an oil change leaves the car’s reminder',
      () async {
        final first = await sell(plate: plate, remindOn: due);

        await sell(
          plate: plate,
          line: sampleLine(
            product: await stock(sampleDraft(grade: 'ATF', sizeMl: 1000)),
          ),
        );

        expect(await unclearedSaleIds(), [first]);
      },
    );

    test('an oil change without a day clears the same car’s reminders, '
        'sent or not, and not another car’s', () async {
      final same = await sell(plate: plate, remindOn: due);
      await source.setSentAt(await reminderOf(same), DateTime(2026, 7, 11));
      final other = await sell(plate: otherPlate, remindOn: due);
      expect(await unclearedSaleIds(), [same, other]);

      await sell(plate: 'قطر1234');

      expect(await unclearedSaleIds(), [other]);
    });

    test('a day on a new sale replaces the same car’s unsent one', () async {
      final older = await sell(plate: plate, remindOn: due);

      final newer = await sell(plate: 'قطر1234', remindOn: later);

      final row = (await streamed()).single;
      expect((row.saleId, row.remindOn), (newer, later));
      expect((await storedFor(older)).clearedBy, newer);
    });

    test('a cash oil change without a day clears nothing', () async {
      final first = await sell(plate: plate, remindOn: due);
      final second = await sell(plate: otherPlate, remindOn: due);

      await sell();

      expect(await unclearedSaleIds(), [first, second]);
    });

    test('another customer’s reminder stays', () async {
      final stranger = await db
          .into(db.customers)
          .insert(CustomersCompanion.insert(name: 'حسن علي'));
      final theirs = await sell(
        plate: plate,
        remindOn: due,
        customerId: stranger,
      );

      await sell(plate: plate);

      expect(await unclearedSaleIds(), [theirs]);
    });

    test(
      'a cash sale with a phone in the draft writes it on the customer',
      () async {
        await sell(phone: '01012345678', remindOn: due);

        final row = await db.select(db.customers).getSingle();
        expect(row.phone, '01012345678');
      },
    );

    test('a cash sale for a new customer saves the phone', () async {
      await source.add(
        sampleSaleDraft(
          customerName: 'حسن علي',
          phone: '01198765432',
          lines: [sampleLine(product: mobil)],
        ),
      );

      final added = await (db.select(
        db.customers,
      )..where((row) => row.name.equals('حسن علي'))).getSingle();
      expect(added.phone, '01198765432');
    });

    test('a draft without a phone keeps the saved one', () async {
      await givePhone('01012345678');

      await sell(plate: plate);
      await sell(phone: '', plate: otherPlate);

      final row = await db.select(db.customers).getSingle();
      expect(row.phone, '01012345678');
    });
  });

  group('kinds', () {
    test(
      'a gearbox change writes a gearbox reminder and leaves the car’s engine one',
      () async {
        final engine = await sell(plate: plate, remindOn: due);

        final gearbox = await sell(
          plate: plate,
          line: gearLine(),
          gearboxOn: later,
        );

        final rows = await db.select(db.reminders).get();
        expect({for (final row in rows) row.kind}, {'engine', 'gearbox'});
        expect(await uncleared(), [(engine, 'engine'), (gearbox, 'gearbox')]);
      },
    );

    test('one sale with engine and gear lines writes both kinds', () async {
      final id = await sell(
        plate: plate,
        lines: [
          sampleLine(product: mobil),
          gearLine(),
        ],
        remindOn: due,
        gearboxOn: later,
      );

      final rows = await db.select(db.reminders).get();
      expect(
        [for (final row in rows) (row.saleId, row.kind)],
        [(id, 'engine'), (id, 'gearbox')],
      );
      expect((await storedKind(id, OilKind.gearbox)).remindOn, later);
    });

    test('an engine change clears only the car’s engine reminders', () async {
      final gearbox = await sell(
        plate: plate,
        line: gearLine(),
        gearboxOn: later,
      );
      final engine = await sell(plate: plate, remindOn: due);

      final newer = await sell(plate: plate, remindOn: later);

      expect(await uncleared(), [(gearbox, 'gearbox'), (newer, 'engine')]);
      expect((await storedFor(engine)).clearedBy, newer);
    });

    test(
      'a visit with its switch off and a plate clears its kind on that car',
      () async {
        final engine = await sell(plate: plate, remindOn: due);
        final gearbox = await sell(
          plate: plate,
          line: gearLine(),
          gearboxOn: later,
        );
        final other = await sell(
          plate: otherPlate,
          line: gearLine(),
          gearboxOn: later,
        );

        final clearer = await sell(plate: plate, line: gearLine());

        expect(await uncleared(), [(engine, 'engine'), (other, 'gearbox')]);
        expect((await storedKind(gearbox, OilKind.gearbox)).clearedBy, clearer);
      },
    );

    test('a visit with its switch off and no plate clears nothing', () async {
      final engine = await sell(plate: plate, remindOn: due);
      final gearbox = await sell(
        plate: plate,
        line: gearLine(),
        gearboxOn: later,
      );

      await sell(
        lines: [
          sampleLine(product: mobil),
          gearLine(),
        ],
      );

      expect(await uncleared(), [(engine, 'engine'), (gearbox, 'gearbox')]);
    });

    test('a blank or spaced plate counts as none', () async {
      final engine = await sell(plate: plate, remindOn: due);

      for (final blank in ['', '  ']) {
        await source.add(
          sampleSaleDraft(
            customerId: customer,
            customerName: 'أحمد سعيد',
            isDebt: true,
            plate: blank,
            lines: [sampleLine(product: mobil)],
          ),
        );
      }

      expect(await uncleared(), [(engine, 'engine')]);
    });

    test(
      'a debt sale with plate «-» and its switch off clears no car',
      () async {
        final engine = await sell(plate: plate, remindOn: due);
        final other = await sell(plate: otherPlate, remindOn: due);

        await source.add(
          sampleSaleDraft(
            customerId: customer,
            customerName: 'أحمد سعيد',
            isDebt: true,
            plate: '-',
            lines: [sampleLine(product: mobil)],
          ),
        );

        expect(await uncleared(), [(engine, 'engine'), (other, 'engine')]);
      },
    );

    test(
      'a visit with its switch on and no plate clears that kind on every car '
      'of the customer',
      () async {
        final first = await sell(plate: plate, remindOn: due);
        final second = await sell(plate: otherPlate, remindOn: due);
        final gearbox = await sell(
          plate: plate,
          line: gearLine(),
          gearboxOn: later,
        );

        final newer = await sell(remindOn: later);

        expect(await uncleared(), [(gearbox, 'gearbox'), (newer, 'engine')]);
        expect((await storedFor(first)).clearedBy, newer);
        expect((await storedFor(second)).clearedBy, newer);
      },
    );

    test('setReminder on the gearbox kind leaves the engine row', () async {
      final id = await sell(
        plate: plate,
        lines: [
          sampleLine(product: mobil),
          gearLine(),
        ],
        remindOn: due,
        gearboxOn: later,
      );
      await source.setSentAt(await reminderOf(id), DateTime(2026, 7, 11));

      await source.setReminder(id, OilKind.gearbox, DateTime(2027, 1, 5));

      final engine = await storedKind(id, OilKind.engine);
      expect((engine.remindOn, engine.sentAt), (due, DateTime(2026, 7, 11)));
      final gearbox = await storedKind(id, OilKind.gearbox);
      expect((gearbox.remindOn, gearbox.sentAt), (DateTime(2027, 1, 5), null));

      await source.setReminder(id, OilKind.gearbox, null);

      expect(await uncleared(), [(id, 'engine')]);
    });

    test('a void brings back the gearbox reminder its sale cleared', () async {
      final gearbox = await sell(
        plate: plate,
        line: gearLine(),
        gearboxOn: later,
      );
      final mistake = await sell(plate: plate, line: gearLine());
      expect(await uncleared(), isEmpty);

      await source.voidSale(mistake);

      expect(await uncleared(), [(gearbox, 'gearbox')]);
    });
  });

  group('own oil', () {
    test(
      'addReminder writes a row with no sale, its customer, car, kind and days',
      () async {
        final id = await ownOil(
          kind: OilKind.gearbox,
          changedOn: DateTime(2026, 3, 10),
        );

        final row = await byId(id);
        expect(
          (
            row.saleId,
            row.customerId,
            row.plate,
            row.kind,
            row.changedOn,
            row.remindOn,
          ),
          (null, customer, plate, 'gearbox', DateTime(2026, 3, 10), due),
        );
        expect((row.sentAt, row.clearedBy, row.replacedBy), (null, null, null));
      },
    );

    test('a new name creates the customer with the phone', () async {
      final id = await source.addReminder(
        sampleReminderDraft(
          customerId: null,
          customerName: 'حسن علي',
          phone: '01198765432',
        ),
      );

      final added = await (db.select(
        db.customers,
      )..where((row) => row.name.equals('حسن علي'))).getSingle();
      expect(added.phone, '01198765432');
      expect((await byId(id)).customerId, added.id);
    });

    test('a typed phone goes on a matched customer', () async {
      await ownOil(phone: '01012345678');

      expect(await phoneOnFile(), '01012345678');
    });

    test(
      'it replaces the customer’s live reminder of its kind on the same car, '
      'sale-backed or own oil',
      () async {
        final sold = await reminderOf(await sell(plate: plate, remindOn: due));

        final first = await ownOil(plate: 'قطر1234');

        expect((await byId(sold)).replacedBy, first);

        final second = await ownOil();

        expect((await byId(first)).replacedBy, second);
        expect(await liveIds(), [second]);
      },
    );

    test('it leaves another kind, another car and another customer', () async {
      final gearbox = await reminderOf(
        await sell(plate: plate, line: gearLine(), gearboxOn: later),
        OilKind.gearbox,
      );
      final otherCar = await ownOil(plate: otherPlate);
      final theirs = await ownOil(customerId: await newCustomer('حسن علي'));

      final id = await ownOil();

      expect(await liveIds(), [gearbox, otherCar, theirs, id]);
    });

    test('with no plate it replaces only the customer’s plateless reminders of '
        'its kind, never a car’s', () async {
      final sold = await reminderOf(await sell(plate: plate, remindOn: due));
      final otherCar = await ownOil(plate: otherPlate);
      final plateless = await ownOil(plate: null);

      final id = await ownOil(plate: ' ');

      expect(await liveIds(), [sold, otherCar, id]);
      expect((await byId(plateless)).replacedBy, id);
    });

    test('two own-oil reminders of different customers both insert', () async {
      final mine = await ownOil();
      final theirs = await ownOil(customerId: await newCustomer('حسن علي'));

      expect(await liveIds(), [mine, theirs]);
    });

    test('deleteReminder brings back what it replaced', () async {
      final older = await ownOil();
      final newer = await ownOil(remindOn: later);
      expect(await liveIds(), [newer]);

      await source.deleteReminder(newer);

      expect(await liveIds(), [older]);
      expect(
        [for (final row in await db.select(db.reminders).get()) row.id],
        [older],
      );
    });

    test('deleteReminder removes a sale-backed row by id', () async {
      final id = await sell(
        plate: plate,
        lines: [
          sampleLine(product: mobil),
          gearLine(),
        ],
        remindOn: due,
        gearboxOn: later,
      );

      await source.deleteReminder(await reminderOf(id));

      expect(await uncleared(), [(id, 'gearbox')]);
    });

    test('rescheduleReminder: a new day clears sent_at; the same day keeps it; '
        'null deletes and brings back what it replaced; '
        'a typed phone goes on its customer', () async {
      final older = await ownOil();
      final id = await ownOil();
      await source.setSentAt(id, DateTime(2026, 7, 11));

      await source.rescheduleReminder(id, DateTime(2026, 7, 10, 18));

      expect((await byId(id)).sentAt, DateTime(2026, 7, 11));

      await source.rescheduleReminder(id, later, phone: ' 01012345678 ');

      final row = await byId(id);
      expect((row.remindOn, row.sentAt), (later, null));
      expect(await phoneOnFile(), '01012345678');

      await source.rescheduleReminder(id, null);

      expect(
        [for (final row in await db.select(db.reminders).get()) row.id],
        [older],
      );
      expect(await liveIds(), [older]);
    });

    test(
      'a sale clears an own-oil reminder of its kind on the same car',
      () async {
        final own = await ownOil();
        final gearbox = await ownOil(kind: OilKind.gearbox);

        final sale = await sell(plate: 'قطر1234', remindOn: later);

        expect((await byId(own)).clearedBy, sale);
        expect((await byId(gearbox)).clearedBy, isNull);
      },
    );

    test('voiding that sale brings the own-oil reminder back', () async {
      final own = await ownOil();
      final mistake = await sell(plate: plate);
      expect((await byId(own)).clearedBy, mistake);

      await source.voidSale(mistake);

      expect((await streamed()).map((reminder) => reminder.id), [own]);
    });
  });

  group('setReminder', () {
    test('writes the day', () async {
      final id = await sell(plate: plate);

      await source.setReminder(id, OilKind.engine, due);

      expect((await storedFor(id)).remindOn, due);
    });

    test('replaces the same car’s newer unsent reminder', () async {
      final older = await sell(plate: plate);
      final newer = await sell(plate: 'قطر1234', remindOn: due);

      await source.setReminder(older, OilKind.engine, later);

      expect(await unclearedSaleIds(), [older]);
      expect((await storedFor(older)).remindOn, later);
      expect(newer, greaterThan(older));
    });

    test('clears the car’s sent reminder and leaves another car’s', () async {
      final sent = await sell(plate: plate, remindOn: due);
      await source.setSentAt(await reminderOf(sent), DateTime(2026, 7, 11));
      final other = await sell(plate: otherPlate, remindOn: due);
      final target = await sell(plate: plate);

      await source.setReminder(target, OilKind.engine, later);

      expect(await unclearedSaleIds(), [other, target]);
    });

    test('null deletes the sale’s reminder', () async {
      final id = await sell(plate: plate, remindOn: due);

      await source.setReminder(id, OilKind.engine, null);

      expect(await db.select(db.reminders).get(), isEmpty);
    });

    test('null on a sale with none is a no-op', () async {
      final id = await sell(plate: plate);

      await source.setReminder(id, OilKind.engine, null);

      expect(await db.select(db.reminders).get(), isEmpty);
    });

    test('an unchanged date keeps sent_at', () async {
      final sent = await sell(plate: plate, remindOn: due);
      await source.setSentAt(await reminderOf(sent), DateTime(2026, 7, 11));

      await source.setReminder(sent, OilKind.engine, due);

      expect(await unclearedSaleIds(), [sent]);
      expect((await storedFor(sent)).sentAt, DateTime(2026, 7, 11));
      expect((await storedFor(sent)).remindOn, due);
    });

    test('an oil change on the same car clears its sent reminder', () async {
      final sent = await sell(plate: plate, remindOn: due);
      await source.setSentAt(await reminderOf(sent), DateTime(2026, 7, 11));

      final newer = await sell(plate: plate, remindOn: later);

      expect(await unclearedSaleIds(), [newer]);
    });

    test('the same day at another hour is still unchanged', () async {
      final sent = await sell(plate: plate, remindOn: due);
      await source.setSentAt(await reminderOf(sent), DateTime(2026, 7, 11));

      await source.setReminder(sent, OilKind.engine, DateTime(2026, 7, 10, 18));

      expect((await storedFor(sent)).sentAt, DateTime(2026, 7, 11));
    });

    test('a new date clears sent_at and keeps one row', () async {
      final id = await sell(plate: plate, remindOn: due);
      await source.setSentAt(await reminderOf(id), DateTime(2026, 7, 11));

      await source.setReminder(id, OilKind.engine, later);

      final row = await db.select(db.reminders).getSingle();
      expect((row.saleId, row.remindOn, row.sentAt), (id, later, null));
    });

    test('a typed phone goes on the sale’s customer, trimmed', () async {
      final id = await sell(plate: plate);

      await source.setReminder(id, OilKind.engine, due, phone: ' 01012345678 ');

      expect(await phoneOnFile(), '01012345678');
      expect((await storedFor(id)).remindOn, due);
    });

    test('a blank phone writes none', () async {
      final id = await sell(plate: plate);

      await source.setReminder(id, OilKind.engine, due, phone: '   ');

      expect(await phoneOnFile(), isNull);
    });

    test(
      'an unchanged day or no reminder still writes a typed phone',
      () async {
        final id = await sell(plate: plate, remindOn: due);
        await source.setSentAt(await reminderOf(id), DateTime(2026, 7, 11));

        await source.setReminder(id, OilKind.engine, due, phone: '01012345678');

        expect(await phoneOnFile(), '01012345678');
        expect((await storedFor(id)).sentAt, DateTime(2026, 7, 11));

        final other = await sell(plate: otherPlate);
        await source.setReminder(
          other,
          OilKind.engine,
          null,
          phone: '01198765432',
        );

        expect(await phoneOnFile(), '01198765432');
      },
    );
  });

  group('a void brings back what its sale cleared', () {
    test('voiding the clearing sale streams the old reminder again', () async {
      final first = await sell(plate: plate, remindOn: due);
      final mistake = await sell(plate: plate);
      expect(await streamed(), isEmpty);

      await source.voidSale(mistake);

      expect((await streamed()).map((reminder) => reminder.saleId), [first]);
    });

    test('a void empties cleared_by on what its sale cleared', () async {
      final first = await sell(plate: plate, remindOn: due);
      final mistake = await sell(plate: plate);
      expect((await storedFor(first)).clearedBy, mistake);

      await source.voidSale(mistake);

      expect((await storedFor(first)).clearedBy, isNull);
    });

    test('a later oil change clears it again', () async {
      final first = await sell(plate: plate, remindOn: due);
      await source.voidSale(await sell(plate: plate));
      expect((await streamed()).map((reminder) => reminder.saleId), [first]);

      await sell(plate: plate);

      expect(await streamed(), isEmpty);
    });

    test('08 shows no reminder while a live sale cleared it, '
        'and shows it again once that sale is voided', () async {
      final first = await sell(plate: plate, remindOn: due);
      final mistake = await sell(plate: plate);
      expect((await source.getInvoice(first)).reminders, isEmpty);

      await source.voidSale(mistake);

      expect(
        (await source.getInvoice(first)).reminders[OilKind.engine]?.remindOn,
        due,
      );
    });

    test('setReminder on a cleared row writes it back', () async {
      final first = await sell(plate: plate, remindOn: due);
      final newer = await sell(plate: plate, remindOn: later);

      await source.setReminder(first, OilKind.engine, DateTime(2026, 9, 1));

      final reminder = (await streamed()).single;
      expect(
        (reminder.saleId, reminder.remindOn),
        (first, DateTime(2026, 9, 1)),
      );
      expect((await storedFor(first)).clearedBy, isNull);
      expect((await storedFor(newer)).clearedBy, first);
    });

    test('a null date on a cleared row keeps it, and voiding its clearer '
        'brings it back', () async {
      final first = await sell(plate: plate, remindOn: due);
      final clearer = await sell(plate: plate);

      await source.setReminder(first, OilKind.engine, null);

      expect(
        [for (final row in await db.select(db.reminders).get()) row.saleId],
        [first],
      );

      await source.voidSale(clearer);

      expect((await streamed()).map((reminder) => reminder.saleId), [first]);
    });

    test('a voided sale’s date writes nothing and clears no car', () async {
      final voided = await sell(plate: plate);
      final current = await sell(plate: plate, remindOn: due);
      await source.voidSale(voided);

      await source.setReminder(voided, OilKind.engine, later);

      expect(await unclearedSaleIds(), [current]);
      expect((await streamed()).map((reminder) => reminder.saleId), [current]);
    });

    test('an unchanged day does not skip a cleared row', () async {
      final first = await sell(plate: plate, remindOn: due);
      await sell(plate: plate, remindOn: later);

      await source.setReminder(first, OilKind.engine, due);

      expect((await streamed()).map((reminder) => reminder.saleId), [first]);
      expect(
        (await source.getInvoice(first)).reminders[OilKind.engine]?.remindOn,
        due,
      );
    });
  });

  group('setSentAt', () {
    test(
      'a sent reminder streams with its time from sentSince on and comes back unmarked',
      () async {
        final id = await sell(plate: plate, remindOn: due);
        expect((await streamed()).single.sentAt, isNull);

        await source.setSentAt(await reminderOf(id), DateTime(2026, 7, 11, 9));

        expect((await streamed()).single.sentAt, DateTime(2026, 7, 11, 9));
        expect(
          await source.watchReminders(sentSince: DateTime(2026, 7, 11)).first,
          hasLength(1),
        );
        expect(
          await source.watchReminders(sentSince: DateTime(2026, 7, 12)).first,
          isEmpty,
        );

        await source.setSentAt(await reminderOf(id), null);

        expect((await streamed()).single.sentAt, isNull);
        expect((await storedFor(id)).sentAt, isNull);
      },
    );

    test('marks only that reminder, not the sale’s other kind', () async {
      final id = await sell(
        plate: plate,
        lines: [
          sampleLine(product: mobil),
          gearLine(),
        ],
        remindOn: due,
        gearboxOn: later,
      );

      await source.setSentAt(
        await reminderOf(id, OilKind.gearbox),
        DateTime(2026, 7, 11),
      );

      expect((await storedKind(id, OilKind.engine)).sentAt, isNull);
      expect(
        (await storedKind(id, OilKind.gearbox)).sentAt,
        DateTime(2026, 7, 11),
      );
    });

    test('the stream follows the write', () async {
      final id = await sell(plate: plate, remindOn: due);
      final seen = source
          .watchReminders(sentSince: DateTime(2000))
          .map(
            (reminders) =>
                reminders.map((reminder) => reminder.sentAt).toList(),
          );

      final expectation = expectLater(
        seen,
        emitsInOrder([
          [null],
          [DateTime(2026, 7, 11)],
        ]),
      );
      await source.setSentAt(await reminderOf(id), DateTime(2026, 7, 11));
      await expectation;
    });
  });

  group('watchReminders', () {
    test('lists a reminder with its customer, car, sale day and oil', () async {
      await givePhone('01012345678');
      final id = await sell(
        plate: plate,
        remindOn: due,
        soldAt: DateTime(2026, 3, 10, 15, 40),
      );

      expect(await streamed(), [
        Reminder(
          id: await reminderOf(id),
          saleId: id,
          customerId: customer,
          name: 'أحمد سعيد',
          phone: '01012345678',
          plate: plate,
          changedOn: DateTime(2026, 3, 10),
          oilBrand: 'Mobil',
          oilGrade: '5W-30',
          remindOn: due,
        ),
      ]);
    });

    test('a customer with no or a blank phone has none to send to', () async {
      await sell(plate: plate, remindOn: due);

      expect((await streamed()).single.phone, isNull);
      expect((await streamed()).single.canSend, isFalse);

      await givePhone('  ');

      expect((await streamed()).single.phone, isNull);
    });

    test('a sale without a plate has none', () async {
      await sell(remindOn: due);

      expect((await streamed()).single.plate, isNull);
    });

    test('is ordered by the day, then the reminder', () async {
      final early = await sell(plate: plate);
      final third = await reminderOf(
        await sell(
          plate: otherPlate,
          remindOn: later,
          customerId: await newCustomer('حسن علي'),
        ),
      );
      final first = await ownOil(
        customerId: await newCustomer('محمود علي'),
        remindOn: due,
      );
      await source.setReminder(early, OilKind.engine, due);
      final second = await reminderOf(early);

      expect((await streamed()).map((reminder) => reminder.id), [
        first,
        second,
        third,
      ]);
    });

    test('an own-oil reminder lists with no sale and no oil', () async {
      await givePhone('01012345678');
      final id = await ownOil(
        kind: OilKind.gearbox,
        changedOn: DateTime(2026, 3, 10),
      );

      expect(await streamed(), [
        Reminder(
          id: id,
          kind: OilKind.gearbox,
          customerId: customer,
          name: 'أحمد سعيد',
          phone: '01012345678',
          plate: plate,
          changedOn: DateTime(2026, 3, 10),
          oilBrand: '',
          oilGrade: '',
          remindOn: due,
        ),
      ]);
    });

    test('an own-oil reminder with a blank plate has none', () async {
      await ownOil(plate: '');

      expect((await streamed()).single.plate, isNull);
    });

    test('a replaced reminder never streams', () async {
      await ownOil();
      final newer = await ownOil(remindOn: later);

      expect((await streamed()).map((reminder) => reminder.id), [newer]);
    });

    test('a gearbox reminder names the gear oil, not the engine oil', () async {
      final id = await sell(
        plate: plate,
        lines: [
          sampleLine(product: mobil),
          gearLine(),
        ],
        remindOn: due,
        gearboxOn: later,
      );

      final reminders = await streamed();

      expect(
        [
          for (final reminder in reminders)
            (reminder.saleId, reminder.kind, reminder.oilGrade),
        ],
        [(id, OilKind.engine, '5W-30'), (id, OilKind.gearbox, '80W-90')],
      );
    });

    test(
      'a sale with several lines is one reminder from its main oil',
      () async {
        final castrol = await stock(
          sampleDraft(brand: 'Castrol', grade: '10W-40', sizeMl: 1000),
        );
        final id = await source.add(
          sampleSaleDraft(
            customerId: customer,
            customerName: 'أحمد سعيد',
            isDebt: true,
            plate: plate,
            lines: [
              sampleLine(product: mobil, qty: 1),
              sampleLine(product: castrol, qty: 2),
            ],
            remindOn: due,
          ),
        );

        final reminders = await streamed();
        expect(reminders.map((reminder) => reminder.saleId), [id]);
        expect(
          (reminders.single.oilBrand, reminders.single.oilGrade),
          ('Mobil', '5W-30'),
        );
      },
    );

    test('a voided sale’s reminder never streams', () async {
      final id = await sell(plate: plate, remindOn: due);
      await markSaleVoided(db, id);

      expect(await streamed(), isEmpty);
      expect((await storedFor(id)).saleId, id);
    });

    test('a sale whose lines no longer make a visit still streams', () async {
      await sell(plate: plate, remindOn: due);
      await (db.update(db.products)..where((row) => row.id.equals(mobil.id)))
          .write(const ProductsCompanion(grade: Value('ATF')));

      final reminder = (await streamed()).single;
      expect((reminder.oilBrand, reminder.oilGrade), ('', ''));
    });

    test('a back-dated sale whose day is already past still streams', () async {
      final id = await sell(
        plate: plate,
        remindOn: DateTime(2026, 1, 15),
        soldAt: DateTime(2025, 11, 1, 10),
      );

      expect((await streamed()).map((reminder) => reminder.saleId), [id]);
    });
  });

  group('getInvoice', () {
    test('carries the customer, the oil change and the reminder', () async {
      final id = await sell(plate: plate, remindOn: due);

      final invoice = await source.getInvoice(id);

      expect(invoice.customerId, customer);
      expect(invoice.visits[OilKind.engine]?.grade, '5W-30');
      expect(invoice.reminders, {
        OilKind.engine: (remindOn: due, sentAt: null),
      });
    });

    test('carries when the reminder was sent', () async {
      final id = await sell(plate: plate, remindOn: due);
      await source.setSentAt(await reminderOf(id), DateTime(2026, 7, 11, 9));

      final invoice = await source.getInvoice(id);

      expect(
        invoice.reminders[OilKind.engine]?.sentAt,
        DateTime(2026, 7, 11, 9),
      );
    });

    test('an oil change with no reminder has none', () async {
      final id = await sell(plate: plate);

      final invoice = await source.getInvoice(id);

      expect(invoice.visits.keys, [OilKind.engine]);
      expect(invoice.reminders, isEmpty);
    });

    test(
      'an older used product with a gear word is not an oil change',
      () async {
        final used = await stock(
          const ProductDraft(
            name: 'زيت فتيس مستعمل',
            brand: '',
            grade: '',
            sizeMl: 20000,
            saleMode: SaleMode.whole,
            cost: Money.zero,
            wholePrice: Money.pounds(300),
            sealedQty: 0,
            looseMl: 0,
            minSealed: 0,
            usedOil: true,
          ),
        );
        final id = await sell(line: sampleLine(product: used, qty: 1));

        final invoice = await source.getInvoice(id);

        expect(invoice.lines.single.usedOil, isTrue);
        expect(invoice.visits, isEmpty);
      },
    );

    test('a sale that is not an oil change says so', () async {
      final coolant = await stock(
        sampleDraft(brand: 'Prestone', grade: 'Coolant', sizeMl: 1000),
      );
      final id = await source.add(
        sampleSaleDraft(
          customerId: customer,
          customerName: 'أحمد سعيد',
          lines: [sampleLine(product: coolant)],
        ),
      );

      final invoice = await source.getInvoice(id);

      expect(invoice.visits, isEmpty);
      expect(invoice.reminderTargets, isEmpty);
    });

    test('an old debt is not an oil change', () async {
      final id = await db
          .into(db.sales)
          .insert(
            SalesCompanion.insert(
              customerId: customer,
              createdAt: DateTime(2026, 1, 5),
              total: 50000,
              isDebt: true,
              plate: const Value(''),
            ),
          );

      expect((await source.getInvoice(id)).visits, isEmpty);
    });

    test('its target is built from the invoice', () async {
      await givePhone('01012345678');
      final id = await sell(
        plate: plate,
        remindOn: due,
        soldAt: DateTime(2026, 3, 10, 15, 40),
      );

      final targets = (await source.getInvoice(id)).reminderTargets;

      expect(targets, [
        ReminderTarget(
          saleId: id,
          kind: OilKind.engine,
          customerId: customer,
          changedOn: DateTime(2026, 3, 10),
          oilGrade: '5W-30',
          remindOn: due,
          hasPhone: true,
        ),
      ]);
    });

    test('carries one entry per live kind', () async {
      final id = await sell(
        plate: plate,
        lines: [
          sampleLine(product: mobil),
          gearLine(),
        ],
        remindOn: due,
        gearboxOn: later,
      );

      final invoice = await source.getInvoice(id);

      expect(invoice.reminders.keys, {OilKind.engine, OilKind.gearbox});
      expect(invoice.reminders[OilKind.gearbox]?.remindOn, later);
      expect(invoice.reminderTargets.map((target) => target.kind), [
        OilKind.engine,
        OilKind.gearbox,
      ]);
    });
  });

  group('«شيل» then «تراجع»', () {
    final sent = DateTime(2026, 7, 9, 18);

    Future<void> removeThenRestore(int id) async {
      final cubit = RemindersCubit(
        repository: SalesRepository(local: source),
        now: () => DateTime(2026, 7, 10, 12),
      )..watch();
      addTearDown(cubit.close);
      await source.setSentAt(id, sent);
      final reminder = (await streamed()).singleWhere((r) => r.id == id);

      expect(await cubit.remove(reminder), isNull);
      expect(await cubit.restore(reminder), isNull);

      await pumpEventQueue();

      expect(cubit.state.all, hasLength(1));
      expect(cubit.state.notified.single.sentAt, sent);
      expect(cubit.state.sendable, isEmpty);
    }

    test('keeps a sent sale-backed reminder sent', () async {
      final saleId = await sell(plate: plate, remindOn: due);
      await removeThenRestore(await reminderOf(saleId));
    });

    test('keeps a sent own-oil reminder sent', () async {
      await removeThenRestore(await ownOil());
    });
  });
}
