# Features

English | [简体中文](../zh/features.md)

[← Back to README](../../README.md)

## Recipes

- Cover image, summary, duration, servings, rating, tags, and price.
- **Price** can be a fixed value or a dynamic range (minimum / maximum / typical); random draws lean toward the typical value.
- **Ingredients**: any number of entries, each with a name, amount, note, and optional image.
- **Steps**: any number of entries; add, delete, and reorder them. Each step supports a title, description, estimated minutes, and an optional image.
- List search by keyword (recipe name / ingredients / tags), tag filter, and sorting by recently updated / rating / duration.
- Add ingredients to the shopping list in one tap; tap the minutes on a step to start a countdown with a notification.
- Save the recipe detail view as a PNG.

## Brands (chains)

- A brand is one **shared menu** plus a **default price** for each dish.
- Brands can have tags (such as "Fast food" or "Buffet"); their shops inherit them.
- Brand detail lists all shops under the brand and can create a new shop from the brand in one tap.
- Changing a default price affects every shop that does not override that dish.
- Deleting a brand copies the shared menu into each shop's own menu at its current prices; shops become independent and no dishes are lost.

## Shops

- Each shop can be set to **delivery only / dine-in only / both**.
- A shop can belong to a brand:
  - It inherits the shared menu, and **every item can have a shop price**; leave it blank to follow the brand default.
  - It can also add any number of **shop-specific dishes**.
- Record name, category, tags, address, phone, rating, notes, and multiple photos.
- A shop can set a **reference price for a meal**, supporting fixed or dynamic ranges with a typical value; when unset, random draws use the dish subtotal.
- Tags are free-form (such as "Buffet", "Open late", "Good for groups"). Shops inherit brand tags, and the category itself also counts as a tag.
- Filter by channel (delivery / dine-in), category, tag, and favorite; search also matches tags.
- Shop detail shows **brand shared menu / shop specials** and marks items with shop overrides.
- Log a meal directly from the detail page and see the shop's meal history.
- **Similar shops**: the bottom of the detail page recommends shops in the same category (for example, KFC lists McDonald's and Burger King); shops without a category fall back to the brand category. Results are sorted by rating and most recently updated, up to 6 shops.
- **Closed shops**: mark a shop as closed. Closed shops are hidden by default (toggle "Include closed" at the top of the list), are excluded from similar-shop recommendations, and cannot receive new meals. History and menus are kept, and the shop can be reopened from its detail page.

## Meals

- A meal is: pick a shop → choose quantities from the menu (brand shared menu + shop specials, plus off-menu items) → total is calculated automatically.
- Record channel (delivery / dine-in), platform (Meituan / Ele.me / other), rating, date, notes, tags, and receipt photos.
- Free-form tags (such as "Overtime meal" or "Group dinner"); filter meals by tag and aggregate spending by tag in stats.
- Delivery and dine-in share one ledger, grouped by month with automatic monthly meal count and spending totals.
- Additional fields include meal slot (breakfast / lunch / dinner / late night), actual paid amount, discount, and number of people.
- Deleting a shop also deletes its meals after confirmation showing how many records will be removed.

## What to eat (random)

- Select one or more modes to limit the candidate pool. "Let fate decide the mode" first picks a random enabled mode, then "Roll" picks the details; without a fixed mode, "Roll" also picks a mode first.
- **Delivery / Dine out** rolls a shop and 1–3 dishes; **Cook** rolls a recipe.
- Set "no repeats for N days" to avoid recently eaten shops and dishes during random draws; if every candidate is filtered out, the restriction relaxes automatically.
- Shop detail shows frequently ordered dishes, and random meal building favors them.
- **Price target**: enter a budget or tap ¥15 / ¥25 / ¥35 / ¥50 / ¥80. All three modes try to get close to the target within budget: delivery and dine-out build a combination, cooking prefers priced recipes; if the target cannot be reached, the cheapest option is used and the overage is shown.
- Recipe and shop prices can be fixed or dynamic ranges; dynamic prices are drawn within range, biased toward the typical value.
- **Tag draw**: select multiple tags with OR matching, for example only "Buffet". Sources include recipe tags, shop tags, shop categories, and inherited brand tags.
- The result can be logged directly via "Log meal", prefilling the shop, dishes, and channel in the meal editor.
- Rolling again avoids the previous result where possible.
- During a roll only progress is shown; the result appears all at once to avoid flicker from varying image heights.

## Shopping list

- Import ingredients from recipe detail in one tap; items with the same name and source are not duplicated.
- Supports categories, units, quantities, and purchase locations; items with the same name merge automatically.
- Manually add items, mark as bought, delete, and clear bought items; pending and bought items are shown separately.

## Statistics

- Dedicated navigation page: this month's spending, average per meal, average rating, and shop spending ranking.
- Last 6 months trend (spending / meal count / average per meal), delivery vs. dine-in share, and spending by meal tag.
- Monthly budget shows progress, remaining amount, and overage.
- Dish ranking aggregates historical dishes by order count and spending.
- Month filter applies to trends, rankings, ratings, and budget; month stats can be viewed by month.

## Backup and restore

- Export all data as JSON, including shopping list and settings.
- Import supports **Overwrite** or **Merge**; before importing, a silent `auto-backup.json` is saved in the data directory as a fallback.
- Import validates the `app` marker and rejects incompatible files.
- Full archive backup exports JSON + images as a single ZIP, and full-package ZIP import restores them.
- Clear all local data with confirmation, including images.

## Interface

- Language: System / Chinese / English. English mode translates UI text automatically; untranslated copy stays in Chinese. Numbers, amounts, dates, units, and common UI phrases also use template translation.
- Theme: System / Light / Dark. Both palettes cover the whole ledger, and System follows the device appearance.
- Language and theme choices are saved locally and included in exported backups.
- Phone layout: page gutters narrow to 16 px; overview uses compact shortcuts and two-column stats; cards and forms fill the screen width.
- Small screens: stats, settings, calendar, random, and detail pages reflow at 320 px width; dialogs and bottom-bar selected states are tuned for one-handed use.
- Responsive layout: sidebar navigation on wide screens, bottom navigation on narrow screens; desktop windows can be resized to phone width and switch automatically.
- Mobile navigation: the bottom bar defaults to 4 entries and can be changed to 3, with selectable pages and ordering in Settings. Other pages are available from "More" on the overview; when the current page is not in the bottom bar, "More" shows the selected state.
- Command palette: desktop `⌘K` / `Ctrl+K` quickly jumps to pages and common actions, with keyboard selection.

## Productivity and organization

- Global search: one search box covers recipes, brands, shops, meals, and shopping list; results sort by relevance and support type filters and recent searches.
- Meal calendar: view meals and spending per day by month; tap a day to view or add records.
- Global timers: multiple step timers run at the same time and keep going across pages.
- Cooking mode: full-screen step-by-step recipe flow with check-offs, step timers, and screen wake lock.
- Random history: records recent roll results and supports "Not this" rerolls.
- Trash: deleted recipes, brands, shops, and meals can be restored; restoring a deleted shop also restores its meals.
- Safe management: merge snapshots, trash capacity limits, and image reference locations.
- Image cleanup: scan and remove orphan images no longer referenced by any record.
- Duplicate merge: detect recipes, brands, and shops with similar names and merge after manual confirmation.

## Performance

- The app shows a loading page first and reads data asynchronously instead of sitting on a blank startup screen.
- Stats queries are cached by key and invalidated on any data change, avoiding repeated full scans in stats and detail pages.
- Images decode at their display size with a maximum resolution cap, saving memory in large image lists.
- Database indexes cover common sorting and filtering such as meal dates and shop relations; clear-data and trash pruning run in transactions.
- The image cleanup page scans directories and file sizes asynchronously so entering it does not block on synchronous I/O.
