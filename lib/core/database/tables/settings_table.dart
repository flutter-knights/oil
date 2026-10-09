import 'package:drift/drift.dart';

@DataClassName('SettingsRow')
class Settings extends Table {
  IntColumn get id => integer()();
  TextColumn get shopName => text()();
  TextColumn get shopPhone => text().nullable()();
  TextColumn get shopAddress => text().nullable()();
  IntColumn get defaultMinSealed => integer().withDefault(const Constant(3))();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'CHECK (id = 1)',
    'CHECK (default_min_sealed >= 0)',
  ];
}
