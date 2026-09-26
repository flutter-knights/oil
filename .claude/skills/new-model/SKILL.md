---
name: new-model
description: Create a new model with manual fromJson/toJson (no code generation)
user-invocable: true
argument-hint: "<model-name>"
---

# Add Model

Place the model at `lib/features/<feature>/model/<model_name>.dart`.

There is no entity/model split — this project has no domain layer, so the model **is** the
type the whole app uses. No `Model` suffix.

```dart
class Well {
  final int id;
  final String name;
  final String? description;
  final DateTime? createdAt;

  const Well({
    required this.id,
    required this.name,
    this.description,
    this.createdAt,
  });

  factory Well.fromJson(Map<String, dynamic> json) => Well(
    id: json['id'] as int,
    name: json['name'] as String? ?? '',
    description: json['description'] as String?,
    createdAt: json['created_at'] != null
        ? DateTime.parse(json['created_at'] as String)
        : null,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    if (description != null) 'description': description,
  };
}
```

## Rules

- No code generation — all `fromJson`/`toJson` is manual, no `build_runner`
- `const` constructor
- Required fields non-nullable, optional fields nullable
- Handle nulls defensively in `fromJson` — the API may return null for anything
- API keys are `snake_case`, Dart fields are `camelCase`
- Nested objects: `Nested.fromJson(json['nested'] as Map<String, dynamic>)`
- Lists: `(json['items'] as List?)?.map((e) => Item.fromJson(e as Map<String, dynamic>)).toList() ?? []`
- `toJson()` only needs the fields the API actually accepts on write — omit read-only ones
- Computed properties (e.g. `displayName`) belong on the model, as long as they are pure
  Dart. Anything needing `Color`, `BuildContext`, or a widget goes in `view/` instead.

## Equality

If instances are compared, put in a list state, or used in `props`, extend `Equatable`:

```dart
class Well extends Equatable {
  // ...
  @override
  List<Object?> get props => [id, name, description, createdAt];
}
```

## Enums

Define API-mapped enums in `lib/features/<feature>/model/enums/<enum_name>.dart` with an
`apiValue` field and a `fromString` factory:

```dart
enum WellStatus {
  active('active'),
  suspended('suspended');

  const WellStatus(this.apiValue);
  final String apiValue;

  static WellStatus? fromString(String? value) {
    if (value == null) return null;
    for (final s in WellStatus.values) {
      if (s.apiValue == value) return s;
    }
    return null;
  }
}
```

Presentation extensions on the enum (`.color`, `.label`) do **not** go here — they need
Flutter types, so they belong in `lib/features/<feature>/view/utils/`.
