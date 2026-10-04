---
name: new-model
description: Create a new plain model (Equatable, no code generation, no JSON until a remote source exists)
user-invocable: true
argument-hint: "<model-name>"
---

# Add Model

Place the model at `lib/features/<feature>/model/<model_name>.dart`.

There is no entity/model split — this project has no domain layer, so the model **is** the
type the whole app uses. No `Model` suffix. Models are local-first: the feature's
`LocalDataSource` maps Drift rows to them, so they carry **no** `fromJson`/`toJson` until a remote
data source needs them. `lib/features/products/model/product.dart` is the reference.

```dart
import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';
import 'sale_mode.dart';

class Product extends Equatable {
  final int id;
  final String? name;
  final String brand;
  final SaleMode saleMode;
  final Money cost;
  final DateTime? stoppedAt;

  const Product({
    required this.id,
    this.name,
    required this.brand,
    required this.saleMode,
    required this.cost,
    this.stoppedAt,
  });

  bool get isStopped => stoppedAt != null;

  @override
  List<Object?> get props => [id, name, brand, saleMode, cost, stoppedAt];
}
```

## Rules

- `const` constructor; extend `Equatable` and list every field in `props`
- Required fields non-nullable, optional fields nullable
- Money is `Money` (integer piasters); quantities in their smallest unit (ml)
- The values a create screen saves are a separate `<Name>Draft` with no `id`
  (`product_draft.dart`)
- Computed properties (`isStopped`) belong on the model when they are pure Dart. Anything
  needing `Color`, `BuildContext`, l10n or a widget goes in `view/` (`view/widgets/product_text.dart`)
- Enums are plain Dart in `model/` (`enum SaleMode { whole, liter, both }`); the data source
  stores `.name` and reads back with `values.byName`

## When a remote data source arrives

Add manual `fromJson`/`toJson` then, with no code generation: API keys `snake_case`, Dart fields
`camelCase`; handle nulls defensively (the API may return null for anything); `toJson()` only
the fields the API accepts on write.
