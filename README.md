# sdui_engine

Build Flutter screens from versioned JSON layouts with registered native components. `sdui_engine` separates the layout structure from the widgets your app supplies, and supports strict validation for development and lenient recovery for remote content.

<div align="center">
  <img src="https://raw.githubusercontent.com/luck-shay/flutterHomeScreenPackage/main/assets/sdui_demo.png?v=0.7.1" width="280" alt="Example screen rendered with sdui_engine"/>
</div>

## Install

```yaml
dependencies:
  sdui_engine: ^0.7.1
```

## Quick start

Register builders for each component type used by your layout. Section and component type names are part of your version-1 JSON contract.

```dart
import 'package:flutter/material.dart';
import 'package:sdui_engine/sdui_engine.dart';

void main() {
  final components = ComponentRegistry()
    ..register('promo_card', (json) {
      return WidgetItemConfig(
        id: json['id'] as String?,
        widget: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(json['title'] as String? ?? 'Promotion'),
          ),
        ),
      );
    });

  final layout = <String, dynamic>{
    'version': 1,
    'sections': [
      {'type': 'header', 'title': 'Welcome'},
      {
        'type': 'content_list',
        'title': 'Offers',
        'items': [
          {'type': 'promo_card', 'id': 'offer-1', 'title': 'A new offer'},
        ],
      },
    ],
  };

  final diagnostics = ValidationResult();
  final config = SduiConfig.fromJson(
    layout,
    componentRegistry: components,
    strictMode: true,
    validationResult: diagnostics,
  );

  runApp(MaterialApp(home: SduiScreen(config: config)));
}
```

## Strict and lenient parsing

Use strict mode to reject malformed input during development or validation:

```dart
try {
  final config = SduiConfig.fromJson(
    payload,
    componentRegistry: components,
    strictMode: true,
  );
} on JsonValidationException catch (error) {
  debugPrint('Invalid layout at ${error.path}: ${error.message}');
} on UnknownSectionException catch (error) {
  debugPrint('Unsupported section: ${error.type}');
} on UnknownComponentException catch (error) {
  debugPrint('Unsupported component: ${error.type}');
}
```

With `strictMode: false` (the default), malformed sections and individual list/grid/banner items are skipped when possible, so valid siblings can still render. Pass a `ValidationResult` to inspect structured diagnostics:

```dart
final diagnostics = ValidationResult();
final config = SduiConfig.fromJson(
  payload,
  componentRegistry: components,
  validationResult: diagnostics,
);

for (final issue in diagnostics.issues) {
  debugPrint('${issue.path}: ${issue.code} (${issue.actual})');
}
```

Issues include severity, stable code, JSON path, expected value shape, actual kind, and recovery action. Existing `errors`, `warnings`, `hasErrors`, and `hasWarnings` remain available. A version mismatch is fatal in both modes. On a root parse failure, keep the last known-good layout or show a host-provided recovery screen rather than replacing it with an empty screen.

Unknown component types can use an explicit `ComponentRegistry` fallback builder. Without one, lenient parsing produces a debug placeholder and strict parsing throws `UnknownComponentException`. Unknown section types are skipped in lenient mode and throw `UnknownSectionException` in strict mode.

## Layout format

Every payload uses `version: 1`. Built-in section types are `header`, `banner`, `action_grid`, `content_list`, and `divider`. Lists, grids, and banners contain registered component objects:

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
        {"type": "promo_card", "id": "offer-1", "title": "A new offer"}
      ]
    }
  ]
}
```

Grid column counts must be positive. Spacing and dimensions must be finite and nonnegative. In lenient mode invalid grid counts and dimensions use safe defaults; strict mode rejects them. Navigation and other actions are parsed as data and delivered to the host through `SduiActionHandler`; the package does not navigate or make network requests itself.

## Parsing and rendering limits

`SduiConfig.fromJsonAsync` provides an asynchronous API but currently yields before calling the same synchronous parser; it does not move parsing to another isolate. Synchronous item-builder failures in built-in item lists are isolated locally. Flutter errors raised later by arbitrary descendant widgets remain the host app's responsibility; use Flutter's normal error handling for those.

The package does not guarantee a particular frame rate or payload size. Validate layouts against your app's own performance and recovery requirements.

## Example app and guide

Run the demo, including a deliberately malformed layout with a visible diagnostics panel:

```sh
cd example
flutter run
```

See [the comprehensive guide](doc/comprehensive_guide.md) for the schema, diagnostics, actions, custom sections, and recovery behavior.
