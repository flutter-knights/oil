// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $ProductsTable extends Products
    with TableInfo<$ProductsTable, ProductRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProductsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _brandMeta = const VerificationMeta('brand');
  @override
  late final GeneratedColumn<String> brand = GeneratedColumn<String>(
    'brand',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _gradeMeta = const VerificationMeta('grade');
  @override
  late final GeneratedColumn<String> grade = GeneratedColumn<String>(
    'grade',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sizeMlMeta = const VerificationMeta('sizeMl');
  @override
  late final GeneratedColumn<int> sizeMl = GeneratedColumn<int>(
    'size_ml',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _saleModeMeta = const VerificationMeta(
    'saleMode',
  );
  @override
  late final GeneratedColumn<String> saleMode = GeneratedColumn<String>(
    'sale_mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL CHECK (sale_mode IN (\'whole\', \'liter\', \'both\'))',
  );
  static const VerificationMeta _costMeta = const VerificationMeta('cost');
  @override
  late final GeneratedColumn<int> cost = GeneratedColumn<int>(
    'cost',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _wholePriceMeta = const VerificationMeta(
    'wholePrice',
  );
  @override
  late final GeneratedColumn<int> wholePrice = GeneratedColumn<int>(
    'whole_price',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _literPriceMeta = const VerificationMeta(
    'literPrice',
  );
  @override
  late final GeneratedColumn<int> literPrice = GeneratedColumn<int>(
    'liter_price',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sealedQtyMeta = const VerificationMeta(
    'sealedQty',
  );
  @override
  late final GeneratedColumn<int> sealedQty = GeneratedColumn<int>(
    'sealed_qty',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _looseMlMeta = const VerificationMeta(
    'looseMl',
  );
  @override
  late final GeneratedColumn<int> looseMl = GeneratedColumn<int>(
    'loose_ml',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _minSealedMeta = const VerificationMeta(
    'minSealed',
  );
  @override
  late final GeneratedColumn<int> minSealed = GeneratedColumn<int>(
    'min_sealed',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stoppedAtMeta = const VerificationMeta(
    'stoppedAt',
  );
  @override
  late final GeneratedColumn<DateTime> stoppedAt = GeneratedColumn<DateTime>(
    'stopped_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    brand,
    grade,
    sizeMl,
    saleMode,
    cost,
    wholePrice,
    literPrice,
    sealedQty,
    looseMl,
    minSealed,
    stoppedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'products';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProductRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    }
    if (data.containsKey('brand')) {
      context.handle(
        _brandMeta,
        brand.isAcceptableOrUnknown(data['brand']!, _brandMeta),
      );
    } else if (isInserting) {
      context.missing(_brandMeta);
    }
    if (data.containsKey('grade')) {
      context.handle(
        _gradeMeta,
        grade.isAcceptableOrUnknown(data['grade']!, _gradeMeta),
      );
    } else if (isInserting) {
      context.missing(_gradeMeta);
    }
    if (data.containsKey('size_ml')) {
      context.handle(
        _sizeMlMeta,
        sizeMl.isAcceptableOrUnknown(data['size_ml']!, _sizeMlMeta),
      );
    } else if (isInserting) {
      context.missing(_sizeMlMeta);
    }
    if (data.containsKey('sale_mode')) {
      context.handle(
        _saleModeMeta,
        saleMode.isAcceptableOrUnknown(data['sale_mode']!, _saleModeMeta),
      );
    } else if (isInserting) {
      context.missing(_saleModeMeta);
    }
    if (data.containsKey('cost')) {
      context.handle(
        _costMeta,
        cost.isAcceptableOrUnknown(data['cost']!, _costMeta),
      );
    } else if (isInserting) {
      context.missing(_costMeta);
    }
    if (data.containsKey('whole_price')) {
      context.handle(
        _wholePriceMeta,
        wholePrice.isAcceptableOrUnknown(data['whole_price']!, _wholePriceMeta),
      );
    }
    if (data.containsKey('liter_price')) {
      context.handle(
        _literPriceMeta,
        literPrice.isAcceptableOrUnknown(data['liter_price']!, _literPriceMeta),
      );
    }
    if (data.containsKey('sealed_qty')) {
      context.handle(
        _sealedQtyMeta,
        sealedQty.isAcceptableOrUnknown(data['sealed_qty']!, _sealedQtyMeta),
      );
    } else if (isInserting) {
      context.missing(_sealedQtyMeta);
    }
    if (data.containsKey('loose_ml')) {
      context.handle(
        _looseMlMeta,
        looseMl.isAcceptableOrUnknown(data['loose_ml']!, _looseMlMeta),
      );
    } else if (isInserting) {
      context.missing(_looseMlMeta);
    }
    if (data.containsKey('min_sealed')) {
      context.handle(
        _minSealedMeta,
        minSealed.isAcceptableOrUnknown(data['min_sealed']!, _minSealedMeta),
      );
    } else if (isInserting) {
      context.missing(_minSealedMeta);
    }
    if (data.containsKey('stopped_at')) {
      context.handle(
        _stoppedAtMeta,
        stoppedAt.isAcceptableOrUnknown(data['stopped_at']!, _stoppedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ProductRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProductRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      ),
      brand: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}brand'],
      )!,
      grade: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}grade'],
      )!,
      sizeMl: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size_ml'],
      )!,
      saleMode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sale_mode'],
      )!,
      cost: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cost'],
      )!,
      wholePrice: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}whole_price'],
      ),
      literPrice: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}liter_price'],
      ),
      sealedQty: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sealed_qty'],
      )!,
      looseMl: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}loose_ml'],
      )!,
      minSealed: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}min_sealed'],
      )!,
      stoppedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}stopped_at'],
      ),
    );
  }

  @override
  $ProductsTable createAlias(String alias) {
    return $ProductsTable(attachedDatabase, alias);
  }
}

class ProductRow extends DataClass implements Insertable<ProductRow> {
  final int id;
  final String? name;
  final String brand;
  final String grade;
  final int sizeMl;
  final String saleMode;
  final int cost;
  final int? wholePrice;
  final int? literPrice;
  final int sealedQty;
  final int looseMl;
  final int minSealed;
  final DateTime? stoppedAt;
  const ProductRow({
    required this.id,
    this.name,
    required this.brand,
    required this.grade,
    required this.sizeMl,
    required this.saleMode,
    required this.cost,
    this.wholePrice,
    this.literPrice,
    required this.sealedQty,
    required this.looseMl,
    required this.minSealed,
    this.stoppedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || name != null) {
      map['name'] = Variable<String>(name);
    }
    map['brand'] = Variable<String>(brand);
    map['grade'] = Variable<String>(grade);
    map['size_ml'] = Variable<int>(sizeMl);
    map['sale_mode'] = Variable<String>(saleMode);
    map['cost'] = Variable<int>(cost);
    if (!nullToAbsent || wholePrice != null) {
      map['whole_price'] = Variable<int>(wholePrice);
    }
    if (!nullToAbsent || literPrice != null) {
      map['liter_price'] = Variable<int>(literPrice);
    }
    map['sealed_qty'] = Variable<int>(sealedQty);
    map['loose_ml'] = Variable<int>(looseMl);
    map['min_sealed'] = Variable<int>(minSealed);
    if (!nullToAbsent || stoppedAt != null) {
      map['stopped_at'] = Variable<DateTime>(stoppedAt);
    }
    return map;
  }

  ProductsCompanion toCompanion(bool nullToAbsent) {
    return ProductsCompanion(
      id: Value(id),
      name: name == null && nullToAbsent ? const Value.absent() : Value(name),
      brand: Value(brand),
      grade: Value(grade),
      sizeMl: Value(sizeMl),
      saleMode: Value(saleMode),
      cost: Value(cost),
      wholePrice: wholePrice == null && nullToAbsent
          ? const Value.absent()
          : Value(wholePrice),
      literPrice: literPrice == null && nullToAbsent
          ? const Value.absent()
          : Value(literPrice),
      sealedQty: Value(sealedQty),
      looseMl: Value(looseMl),
      minSealed: Value(minSealed),
      stoppedAt: stoppedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(stoppedAt),
    );
  }

  factory ProductRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProductRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String?>(json['name']),
      brand: serializer.fromJson<String>(json['brand']),
      grade: serializer.fromJson<String>(json['grade']),
      sizeMl: serializer.fromJson<int>(json['sizeMl']),
      saleMode: serializer.fromJson<String>(json['saleMode']),
      cost: serializer.fromJson<int>(json['cost']),
      wholePrice: serializer.fromJson<int?>(json['wholePrice']),
      literPrice: serializer.fromJson<int?>(json['literPrice']),
      sealedQty: serializer.fromJson<int>(json['sealedQty']),
      looseMl: serializer.fromJson<int>(json['looseMl']),
      minSealed: serializer.fromJson<int>(json['minSealed']),
      stoppedAt: serializer.fromJson<DateTime?>(json['stoppedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String?>(name),
      'brand': serializer.toJson<String>(brand),
      'grade': serializer.toJson<String>(grade),
      'sizeMl': serializer.toJson<int>(sizeMl),
      'saleMode': serializer.toJson<String>(saleMode),
      'cost': serializer.toJson<int>(cost),
      'wholePrice': serializer.toJson<int?>(wholePrice),
      'literPrice': serializer.toJson<int?>(literPrice),
      'sealedQty': serializer.toJson<int>(sealedQty),
      'looseMl': serializer.toJson<int>(looseMl),
      'minSealed': serializer.toJson<int>(minSealed),
      'stoppedAt': serializer.toJson<DateTime?>(stoppedAt),
    };
  }

  ProductRow copyWith({
    int? id,
    Value<String?> name = const Value.absent(),
    String? brand,
    String? grade,
    int? sizeMl,
    String? saleMode,
    int? cost,
    Value<int?> wholePrice = const Value.absent(),
    Value<int?> literPrice = const Value.absent(),
    int? sealedQty,
    int? looseMl,
    int? minSealed,
    Value<DateTime?> stoppedAt = const Value.absent(),
  }) => ProductRow(
    id: id ?? this.id,
    name: name.present ? name.value : this.name,
    brand: brand ?? this.brand,
    grade: grade ?? this.grade,
    sizeMl: sizeMl ?? this.sizeMl,
    saleMode: saleMode ?? this.saleMode,
    cost: cost ?? this.cost,
    wholePrice: wholePrice.present ? wholePrice.value : this.wholePrice,
    literPrice: literPrice.present ? literPrice.value : this.literPrice,
    sealedQty: sealedQty ?? this.sealedQty,
    looseMl: looseMl ?? this.looseMl,
    minSealed: minSealed ?? this.minSealed,
    stoppedAt: stoppedAt.present ? stoppedAt.value : this.stoppedAt,
  );
  ProductRow copyWithCompanion(ProductsCompanion data) {
    return ProductRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      brand: data.brand.present ? data.brand.value : this.brand,
      grade: data.grade.present ? data.grade.value : this.grade,
      sizeMl: data.sizeMl.present ? data.sizeMl.value : this.sizeMl,
      saleMode: data.saleMode.present ? data.saleMode.value : this.saleMode,
      cost: data.cost.present ? data.cost.value : this.cost,
      wholePrice: data.wholePrice.present
          ? data.wholePrice.value
          : this.wholePrice,
      literPrice: data.literPrice.present
          ? data.literPrice.value
          : this.literPrice,
      sealedQty: data.sealedQty.present ? data.sealedQty.value : this.sealedQty,
      looseMl: data.looseMl.present ? data.looseMl.value : this.looseMl,
      minSealed: data.minSealed.present ? data.minSealed.value : this.minSealed,
      stoppedAt: data.stoppedAt.present ? data.stoppedAt.value : this.stoppedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProductRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('brand: $brand, ')
          ..write('grade: $grade, ')
          ..write('sizeMl: $sizeMl, ')
          ..write('saleMode: $saleMode, ')
          ..write('cost: $cost, ')
          ..write('wholePrice: $wholePrice, ')
          ..write('literPrice: $literPrice, ')
          ..write('sealedQty: $sealedQty, ')
          ..write('looseMl: $looseMl, ')
          ..write('minSealed: $minSealed, ')
          ..write('stoppedAt: $stoppedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    brand,
    grade,
    sizeMl,
    saleMode,
    cost,
    wholePrice,
    literPrice,
    sealedQty,
    looseMl,
    minSealed,
    stoppedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProductRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.brand == this.brand &&
          other.grade == this.grade &&
          other.sizeMl == this.sizeMl &&
          other.saleMode == this.saleMode &&
          other.cost == this.cost &&
          other.wholePrice == this.wholePrice &&
          other.literPrice == this.literPrice &&
          other.sealedQty == this.sealedQty &&
          other.looseMl == this.looseMl &&
          other.minSealed == this.minSealed &&
          other.stoppedAt == this.stoppedAt);
}

class ProductsCompanion extends UpdateCompanion<ProductRow> {
  final Value<int> id;
  final Value<String?> name;
  final Value<String> brand;
  final Value<String> grade;
  final Value<int> sizeMl;
  final Value<String> saleMode;
  final Value<int> cost;
  final Value<int?> wholePrice;
  final Value<int?> literPrice;
  final Value<int> sealedQty;
  final Value<int> looseMl;
  final Value<int> minSealed;
  final Value<DateTime?> stoppedAt;
  const ProductsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.brand = const Value.absent(),
    this.grade = const Value.absent(),
    this.sizeMl = const Value.absent(),
    this.saleMode = const Value.absent(),
    this.cost = const Value.absent(),
    this.wholePrice = const Value.absent(),
    this.literPrice = const Value.absent(),
    this.sealedQty = const Value.absent(),
    this.looseMl = const Value.absent(),
    this.minSealed = const Value.absent(),
    this.stoppedAt = const Value.absent(),
  });
  ProductsCompanion.insert({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    required String brand,
    required String grade,
    required int sizeMl,
    required String saleMode,
    required int cost,
    this.wholePrice = const Value.absent(),
    this.literPrice = const Value.absent(),
    required int sealedQty,
    required int looseMl,
    required int minSealed,
    this.stoppedAt = const Value.absent(),
  }) : brand = Value(brand),
       grade = Value(grade),
       sizeMl = Value(sizeMl),
       saleMode = Value(saleMode),
       cost = Value(cost),
       sealedQty = Value(sealedQty),
       looseMl = Value(looseMl),
       minSealed = Value(minSealed);
  static Insertable<ProductRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? brand,
    Expression<String>? grade,
    Expression<int>? sizeMl,
    Expression<String>? saleMode,
    Expression<int>? cost,
    Expression<int>? wholePrice,
    Expression<int>? literPrice,
    Expression<int>? sealedQty,
    Expression<int>? looseMl,
    Expression<int>? minSealed,
    Expression<DateTime>? stoppedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (brand != null) 'brand': brand,
      if (grade != null) 'grade': grade,
      if (sizeMl != null) 'size_ml': sizeMl,
      if (saleMode != null) 'sale_mode': saleMode,
      if (cost != null) 'cost': cost,
      if (wholePrice != null) 'whole_price': wholePrice,
      if (literPrice != null) 'liter_price': literPrice,
      if (sealedQty != null) 'sealed_qty': sealedQty,
      if (looseMl != null) 'loose_ml': looseMl,
      if (minSealed != null) 'min_sealed': minSealed,
      if (stoppedAt != null) 'stopped_at': stoppedAt,
    });
  }

  ProductsCompanion copyWith({
    Value<int>? id,
    Value<String?>? name,
    Value<String>? brand,
    Value<String>? grade,
    Value<int>? sizeMl,
    Value<String>? saleMode,
    Value<int>? cost,
    Value<int?>? wholePrice,
    Value<int?>? literPrice,
    Value<int>? sealedQty,
    Value<int>? looseMl,
    Value<int>? minSealed,
    Value<DateTime?>? stoppedAt,
  }) {
    return ProductsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      grade: grade ?? this.grade,
      sizeMl: sizeMl ?? this.sizeMl,
      saleMode: saleMode ?? this.saleMode,
      cost: cost ?? this.cost,
      wholePrice: wholePrice ?? this.wholePrice,
      literPrice: literPrice ?? this.literPrice,
      sealedQty: sealedQty ?? this.sealedQty,
      looseMl: looseMl ?? this.looseMl,
      minSealed: minSealed ?? this.minSealed,
      stoppedAt: stoppedAt ?? this.stoppedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (brand.present) {
      map['brand'] = Variable<String>(brand.value);
    }
    if (grade.present) {
      map['grade'] = Variable<String>(grade.value);
    }
    if (sizeMl.present) {
      map['size_ml'] = Variable<int>(sizeMl.value);
    }
    if (saleMode.present) {
      map['sale_mode'] = Variable<String>(saleMode.value);
    }
    if (cost.present) {
      map['cost'] = Variable<int>(cost.value);
    }
    if (wholePrice.present) {
      map['whole_price'] = Variable<int>(wholePrice.value);
    }
    if (literPrice.present) {
      map['liter_price'] = Variable<int>(literPrice.value);
    }
    if (sealedQty.present) {
      map['sealed_qty'] = Variable<int>(sealedQty.value);
    }
    if (looseMl.present) {
      map['loose_ml'] = Variable<int>(looseMl.value);
    }
    if (minSealed.present) {
      map['min_sealed'] = Variable<int>(minSealed.value);
    }
    if (stoppedAt.present) {
      map['stopped_at'] = Variable<DateTime>(stoppedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProductsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('brand: $brand, ')
          ..write('grade: $grade, ')
          ..write('sizeMl: $sizeMl, ')
          ..write('saleMode: $saleMode, ')
          ..write('cost: $cost, ')
          ..write('wholePrice: $wholePrice, ')
          ..write('literPrice: $literPrice, ')
          ..write('sealedQty: $sealedQty, ')
          ..write('looseMl: $looseMl, ')
          ..write('minSealed: $minSealed, ')
          ..write('stoppedAt: $stoppedAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $ProductsTable products = $ProductsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [products];
}

typedef $$ProductsTableCreateCompanionBuilder =
    ProductsCompanion Function({
      Value<int> id,
      Value<String?> name,
      required String brand,
      required String grade,
      required int sizeMl,
      required String saleMode,
      required int cost,
      Value<int?> wholePrice,
      Value<int?> literPrice,
      required int sealedQty,
      required int looseMl,
      required int minSealed,
      Value<DateTime?> stoppedAt,
    });
typedef $$ProductsTableUpdateCompanionBuilder =
    ProductsCompanion Function({
      Value<int> id,
      Value<String?> name,
      Value<String> brand,
      Value<String> grade,
      Value<int> sizeMl,
      Value<String> saleMode,
      Value<int> cost,
      Value<int?> wholePrice,
      Value<int?> literPrice,
      Value<int> sealedQty,
      Value<int> looseMl,
      Value<int> minSealed,
      Value<DateTime?> stoppedAt,
    });

class $$ProductsTableFilterComposer
    extends Composer<_$AppDatabase, $ProductsTable> {
  $$ProductsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get brand => $composableBuilder(
    column: $table.brand,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get grade => $composableBuilder(
    column: $table.grade,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sizeMl => $composableBuilder(
    column: $table.sizeMl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get saleMode => $composableBuilder(
    column: $table.saleMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get cost => $composableBuilder(
    column: $table.cost,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get wholePrice => $composableBuilder(
    column: $table.wholePrice,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get literPrice => $composableBuilder(
    column: $table.literPrice,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sealedQty => $composableBuilder(
    column: $table.sealedQty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get looseMl => $composableBuilder(
    column: $table.looseMl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get minSealed => $composableBuilder(
    column: $table.minSealed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get stoppedAt => $composableBuilder(
    column: $table.stoppedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ProductsTableOrderingComposer
    extends Composer<_$AppDatabase, $ProductsTable> {
  $$ProductsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get brand => $composableBuilder(
    column: $table.brand,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get grade => $composableBuilder(
    column: $table.grade,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sizeMl => $composableBuilder(
    column: $table.sizeMl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get saleMode => $composableBuilder(
    column: $table.saleMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get cost => $composableBuilder(
    column: $table.cost,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get wholePrice => $composableBuilder(
    column: $table.wholePrice,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get literPrice => $composableBuilder(
    column: $table.literPrice,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sealedQty => $composableBuilder(
    column: $table.sealedQty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get looseMl => $composableBuilder(
    column: $table.looseMl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get minSealed => $composableBuilder(
    column: $table.minSealed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get stoppedAt => $composableBuilder(
    column: $table.stoppedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ProductsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ProductsTable> {
  $$ProductsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get brand =>
      $composableBuilder(column: $table.brand, builder: (column) => column);

  GeneratedColumn<String> get grade =>
      $composableBuilder(column: $table.grade, builder: (column) => column);

  GeneratedColumn<int> get sizeMl =>
      $composableBuilder(column: $table.sizeMl, builder: (column) => column);

  GeneratedColumn<String> get saleMode =>
      $composableBuilder(column: $table.saleMode, builder: (column) => column);

  GeneratedColumn<int> get cost =>
      $composableBuilder(column: $table.cost, builder: (column) => column);

  GeneratedColumn<int> get wholePrice => $composableBuilder(
    column: $table.wholePrice,
    builder: (column) => column,
  );

  GeneratedColumn<int> get literPrice => $composableBuilder(
    column: $table.literPrice,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sealedQty =>
      $composableBuilder(column: $table.sealedQty, builder: (column) => column);

  GeneratedColumn<int> get looseMl =>
      $composableBuilder(column: $table.looseMl, builder: (column) => column);

  GeneratedColumn<int> get minSealed =>
      $composableBuilder(column: $table.minSealed, builder: (column) => column);

  GeneratedColumn<DateTime> get stoppedAt =>
      $composableBuilder(column: $table.stoppedAt, builder: (column) => column);
}

class $$ProductsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProductsTable,
          ProductRow,
          $$ProductsTableFilterComposer,
          $$ProductsTableOrderingComposer,
          $$ProductsTableAnnotationComposer,
          $$ProductsTableCreateCompanionBuilder,
          $$ProductsTableUpdateCompanionBuilder,
          (
            ProductRow,
            BaseReferences<_$AppDatabase, $ProductsTable, ProductRow>,
          ),
          ProductRow,
          PrefetchHooks Function()
        > {
  $$ProductsTableTableManager(_$AppDatabase db, $ProductsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProductsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProductsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProductsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String?> name = const Value.absent(),
                Value<String> brand = const Value.absent(),
                Value<String> grade = const Value.absent(),
                Value<int> sizeMl = const Value.absent(),
                Value<String> saleMode = const Value.absent(),
                Value<int> cost = const Value.absent(),
                Value<int?> wholePrice = const Value.absent(),
                Value<int?> literPrice = const Value.absent(),
                Value<int> sealedQty = const Value.absent(),
                Value<int> looseMl = const Value.absent(),
                Value<int> minSealed = const Value.absent(),
                Value<DateTime?> stoppedAt = const Value.absent(),
              }) => ProductsCompanion(
                id: id,
                name: name,
                brand: brand,
                grade: grade,
                sizeMl: sizeMl,
                saleMode: saleMode,
                cost: cost,
                wholePrice: wholePrice,
                literPrice: literPrice,
                sealedQty: sealedQty,
                looseMl: looseMl,
                minSealed: minSealed,
                stoppedAt: stoppedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String?> name = const Value.absent(),
                required String brand,
                required String grade,
                required int sizeMl,
                required String saleMode,
                required int cost,
                Value<int?> wholePrice = const Value.absent(),
                Value<int?> literPrice = const Value.absent(),
                required int sealedQty,
                required int looseMl,
                required int minSealed,
                Value<DateTime?> stoppedAt = const Value.absent(),
              }) => ProductsCompanion.insert(
                id: id,
                name: name,
                brand: brand,
                grade: grade,
                sizeMl: sizeMl,
                saleMode: saleMode,
                cost: cost,
                wholePrice: wholePrice,
                literPrice: literPrice,
                sealedQty: sealedQty,
                looseMl: looseMl,
                minSealed: minSealed,
                stoppedAt: stoppedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ProductsTable, ProductRow>(table),
                  BaseReferences<_$AppDatabase, $ProductsTable, ProductRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ProductsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProductsTable,
      ProductRow,
      $$ProductsTableFilterComposer,
      $$ProductsTableOrderingComposer,
      $$ProductsTableAnnotationComposer,
      $$ProductsTableCreateCompanionBuilder,
      $$ProductsTableUpdateCompanionBuilder,
      (ProductRow, BaseReferences<_$AppDatabase, $ProductsTable, ProductRow>),
      ProductRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$ProductsTableTableManager get products =>
      $$ProductsTableTableManager(_db, _db.products);
}
