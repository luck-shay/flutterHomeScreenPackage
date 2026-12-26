# sdui_engine example

This app demonstrates a version-1 JSON layout rendered with `sdui_engine`, custom section and component builders, action delegation, and lenient recovery.

## Run

```sh
flutter pub get
flutter run
```

Open the **Resilience** tab to load `assets/malformed_layout.json`. The layout includes an invalid section and a null list item; the diagnostics panel displays their paths while valid sections and item cards continue to render.

The standard home demo is defined by `assets/swiggy_home.json`. Update the component registry in `lib/main.dart` when adding new item types.
