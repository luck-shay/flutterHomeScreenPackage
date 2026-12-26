# sdui_engine developer guide

This guide documents the version-1 layout format and the parsing and rendering behavior available in `sdui_engine` 0.7.1.

## Install and render

Add the package to `pubspec.yaml`:

```yaml
dependencies:
  sdui_engine: ^0.7.1
```

Create a `ComponentRegistry` for the component types owned by your app, parse a version-1 payload into `SduiConfig`, and render it with `SduiScreen`:

```dart
final registry = ComponentRegistry()
  ..register('product_card', (json) {
    return WidgetItemConfig(
      id: json['id'] as String?,
      widget: ProductCard(title: json['title'] as String? ?? 'Product'),
    );
  });

final config = SduiConfig.fromJson(
  payload,
  componentRegistry: registry,
  strictMode: false,
  validationResult: validation,
);

MaterialApp(home: SduiScreen(config: config));
```

Component builders return an `ItemConfig` (often `WidgetItemConfig`). Sections containing `items`, `actions`, or `banners` require a registry, even when the corresponding collection is absent.

## Version-1 payload

The root object requires integer `version: 1` and a `sections` array. Root version mismatches are fatal in strict and lenient modes. Missing or malformed root structure is reported separately from a valid empty `sections` array. Hosts should keep their last known-good configuration or show a recovery UI if root parsing fails.

The built-in section types are:

| `type` | Fields |
| --- | --- |
| `header` | `title`, optional `subtitle`, `id`, and `spacingBelow` |
| `banner` | `banners`, optional `layoutType` (`standard` or `carousel`) and `autoPlay` |
| `action_grid` | `actions`, optional positive `crossAxisCount` and nonnegative `spacing` |
| `content_list` | `items`, optional `title`, `layoutType` (`vertical` or `horizontal`), `itemSpacing`, `horizontalHeight`, and pagination fields |
| `divider` | optional `height`, `thickness`, and `colorValue` |

Each item in those collections is an object whose `type` maps to a registered component builder. Numeric color values are Flutter ARGB integers. The following example uses the current wire format:

```json
{
  "version": 1,
  "sections": [
    {"type": "header", "title": "Welcome"},
    {
      "type": "content_list",
      "title": "Featured",
      "layoutType": "horizontal",
      "items": [
        {"type": "product_card", "id": "p-1", "title": "Product"}
      ]
    }
  ]
}
```

## Strict parsing and resilient parsing

Use `strictMode: true` for schema checks before shipping a layout. Structural errors throw `JsonValidationException` with a path where available. Unknown registered section and component types retain their dedicated `UnknownSectionException` and `UnknownComponentException` behavior. An explicitly configured component fallback is used for an unknown component in either mode.

Lenient mode skips malformed individual sections and nested items where possible and continues in original order. Missing optional collections are treated as empty. Malformed non-null collections produce diagnostics and recover as empty collections. Invalid dimensions and enum values use documented defaults and produce diagnostics. Unknown sections are skipped; unknown components use the explicit fallback when supplied, otherwise they render a debug placeholder.

For a malformed root, do not treat the recovered empty view as a successful replacement for known-good content. Version incompatibility is always fatal.

## Diagnostics

Pass one `ValidationResult` to each parse and inspect its `issues` after parsing:

```dart
final validation = ValidationResult();
final config = SduiConfig.fromJson(
  payload,
  componentRegistry: registry,
  validationResult: validation,
);

for (final issue in validation.issues) {
  debugPrint(
    '${issue.severity.name} ${issue.code} at ${issue.path}: '
    'expected ${issue.expected}, got ${issue.actual}; ${issue.recovery}',
  );
}
```

`ValidationIssue` exposes severity, stable code, path, expected shape/range, actual kind, and recovery. `errors`, `warnings`, `hasErrors`, `hasWarnings`, `addError`, and `addWarning` remain available for existing callers. Diagnostics are associated with the result object passed to that parse; create a new result for each request if parse-local reporting is desired. Avoid logging raw payloads or user data.

`debugMode` opts into engine debug logging and unknown-component placeholders. Provide `errorWidgetBuilder` to customize the screen's synchronous section-build fallback. These mechanisms do not catch arbitrary errors raised later by descendant widgets; configure Flutter's normal framework/platform error handlers in the host app.

## Actions

Actions are declarative data for the host to interpret. Supported types are `navigate`, `api_call`, `analytics_event`, and `composite`. The engine does not execute routes, HTTP calls, or analytics automatically.

```json
{
  "type": "navigate",
  "route": "/products/42",
  "params": {"source": "featured"}
}
```

Parse an action with `SduiAction.fromJson`. Malformed and unknown actions return `null` in lenient mode and generate diagnostics when a `ValidationResult` is supplied. Strict mode rejects malformed action types, routes, parameters, and composites. Invalid composites are rejected as a whole rather than partially executed; composite nesting is bounded.

Implement `SduiActionHandler` in the host and pass it to `SduiScreen`. Components can retrieve it with `SduiActionHandlerProvider.of(context)`. The host decides which actions are allowed and how to execute them.

## Custom sections and fallback components

`customSectionBuilders` lets the host map additional section type strings to `SduiSectionConfig` objects:

```dart
final config = SduiConfig.fromJson(
  payload,
  componentRegistry: registry,
  customSectionBuilders: {
    'host_banner': (json, registry, {strictMode = false, validationResult}) {
      return CustomSectionConfig(
        id: json['id'] as String?,
        builder: (context) => const HostBannerWidget(),
      );
    },
  },
);
```

For unknown component types, an explicit fallback can return an app-specific `ItemConfig`:

```dart
final registry = ComponentRegistry(
  fallbackBuilder: (type, json) => WidgetItemConfig(
    widget: Text('Unsupported component: $type'),
  ),
);
```

Use production-safe fallback UI; avoid exposing diagnostic payloads to end users.

## Layout safety and performance

Grid counts are required to be positive; spacing and dimensions must be finite and nonnegative. Lenient parsing defaults invalid grid values, while strict parsing rejects them. Synchronous exceptions from an item builder in the built-in list/grid/banner widgets are isolated to that item. This does not isolate errors thrown later during descendant widget layout or paint.

`SduiConfig.fromJsonAsync` yields asynchronously, then invokes the same synchronous parsing logic. It is not isolate parsing and does not guarantee that large inputs avoid main-thread work. There is no performance guarantee for a specific payload size or frame rate; profile your app with representative layouts.

## Demo

The example app loads a normal layout and includes a resilience tab that deliberately parses malformed content in lenient mode. The visible diagnostics panel shows invalid JSON paths while healthy sections and items remain rendered.

```sh
cd example
flutter pub get
flutter run
```
