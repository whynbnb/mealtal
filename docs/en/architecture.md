# Architecture & Data

English | [简体中文](../zh/architecture.md)

[← Back to README](../../README.md)

## Tech stack

| Layer | Choice |
| --- | --- |
| UI | Flutter 3.50 / `material_ui` (Material was split from the SDK in Flutter 3.47+) |
| State | `provider` + `ChangeNotifier` |
| Storage | SQLite (mobile `sqflite`, desktop `sqflite_common_ffi`); each record is stored as JSON in a `data` column |
| Images | Selected files are copied into the app data directory; only file names are stored |
| File picking | `file_picker` (Android / iOS / macOS / Windows / Linux) |
| Icons | `flutter_launcher_icons` |

## Data model

```text
PriceInfo ── mode               // fixed / ranged
          ├── value            // fixed price
          └── min / max / typical  // dynamic range and typical value

Brand ── tags[]                 // brand tags, inherited by shops
     └── BrandDish[]            // shared menu + default prices
  └── Shop[]  (brandId)

Recipe ── price                 // price of the dish (fixed / dynamic)
Shop ── price                   // reference price for a meal (fixed / dynamic)
     ├── closed                // closed: keep data, exclude from recommendations and new meals
     ├── tags[]                 // free-form tags used in filters and random draws
     ├── priceOverrides{}       // brand dish → shop price (missing = follow brand)
     ├── ShopDish[]             // shop-specific dishes
     └── Meal[]  (shopId)

Meal ── tags[]                  // meal tags for filtering and stats
     └── MealItem[]             // dish name / unit price / quantity snapshot

ShoppingList ── ShoppingItem[]  // name / amount / note / source / bought
prefs ── avoidDays              // random-draw no-repeat window in days
```

- Each shop's effective menu is computed by `buildMenu(shop, brand)`: brand dishes use `shop price ?? brand price`, then shop-specific dishes are appended.
- "Similar shops" are not stored separately: shops are filtered in real time by `Shop.category` (falling back to the brand category), sorted by rating and most recently updated, and limited to 6.
- Meals store a **snapshot** of dish names and prices, so later menu or brand price changes never rewrite history.
- Every record is stored as JSON in SQLite (the `data` column) with `created_at` / `updated_at` / `eaten_at` / `shop_id` columns for sorting and cascades.
- The database has only the current schema (recipes / shops / meals / brands) and is created on first launch; there is no migration logic in v0.1.

## Project structure

```text
lib/
  main.dart                 Startup: init image directory → open database → load state
  app.dart                  MaterialApp / theme / localization / loading page
  app_info.dart             Name, version (aligned with pubspec), license id
  theme/steel_theme.dart    Palette and type scale (steel plate + molten ember orange)
  data/
    models.dart             Recipe / Brand / Shop / Meal and buildMenu
    db.dart                 SQLite opening, tables, and indexes
    repository.dart         Data access (JSON + relation columns), transactions
    image_store.dart        Image persistence and resolution
  state/app_state.dart      Global state, tag aggregation, stats cache, export, brand deletion
  state/dice.dart           Random picker: modes, budget, tags, no-repeat, favorites, combos
  state/timer_service.dart  Global step timers
  l10n/                     Chinese/English text, phrase and template translation
  util/format.dart          Date / money formatting
  util/snapshot.dart        Save a widget as PNG
  ui/
    layout.dart             Phone breakpoint and page padding
    shell.dart              Sidebar / bottom navigation / grid background / More sheet
    widgets/                Steel buttons, inputs, cards, images, price editor
    pages/                  Overview / recipes / brands / shops / meals / stats / settings
                            + shopping list / random / timers / calendar / trash / media cleanup
                            + editors and detail pages
test/
  widget_test.dart          Model round trips, shop/brand tags, channels, brand overrides, meal combos
  dice_test.dart            Random tag filters, budget cap/fallback, no-repeat, favorites, reroll avoidance
  features_test.dart        Shopping list, import merge/overwrite, stats aggregation, cache invalidation
  app_smoke_test.dart       Wide/narrow rendering of all pages, phone layout, startup splash, 320 px layout
```

## Local data & storage

App data (database + images) lives in the system Application Support directory:

| Platform | Location |
| --- | --- |
| macOS | `~/Library/Containers/me.whynbnb.mealtal/Data/Library/Application Support/me.whynbnb.mealtal/` |
| iOS | App sandbox `Library/Application Support/me.whynbnb.mealtal/` |
| Android | App private `files/` directory (`getApplicationSupportDirectory()`) |
| Windows | App directory under `%APPDATA%` |
| Linux | App directory under `~/.local/share/` |

- `data/mealtal.db` — database
- `media/` — all images

The Settings page shows the real path on the current device and can copy it in one tap. To move devices, copy both directories together, or use "Export all data" for JSON.

## Performance notes

- Startup mounts the UI immediately with a loading page, then loads data asynchronously.
- Stats, tags, image references, duplicate detection, and related queries are memoized by key and invalidated together when data changes.
- Images decode at display size with a 1600 px cap; list thumbnails do not allocate full-resolution bitmaps.
- Common date/shop/trash/random-history queries have indexes; clear-data and trash pruning are transactional.
- The media cleanup page scans directories and file sizes asynchronously.
