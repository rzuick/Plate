# Plate — a gentle food-variety helper

A SwiftUI app for autistic people and people with ARFID. It tracks the foods you're comfortable eating, remembers what you last ate, and gently suggests a next food that nudges your week toward variety across the food-pyramid groups, without ever framing eating as a test you can fail.

---

## Setup (about 10 minutes)

1. **Create an Xcode project.** In Xcode: *File → New → Project → iOS → App*.
   - Product name: **Plate** (the unit tests use `@testable import Plate`)
   - Interface: **SwiftUI**
   - Storage: **SwiftData** (or None: the code sets up its own container)
   - Minimum deployment: **iOS 17.0** (required for SwiftData + Swift Charts)
   - Delete the starter `ContentView.swift`, the default `PlateApp.swift`/`<Name>App.swift`, and any starter `Item.swift` so they don't collide with the files here.
2. **Add the source files.** Drag the `Models`, `Services`, `Views`, `Support`, and `App` folders into your project (choose *"Create groups"*, target **Plate**). Everything is plain Swift; no packages are required.
3. **Add the tests (optional).** If you checked *Include Tests*, drag `PlateTests/*.swift` into the **PlateTests** target and run with ⌘U.
4. **Get a free USDA API key** (1 minute): <https://fdc.nal.usda.gov/api-key-signup.html>. Open `Services/FoodSearchService.swift` and replace `"DEMO_KEY"` with your key. `DEMO_KEY` works for a few test searches but is rate-limited.
5. **Notifications** (for the weekly check-in) work out of the box on device and simulator through `ReminderManager`. Local notifications don't need a capability toggle.
6. **Run.** ⌘R. Add a few foods in the **Add** tab, log a couple from **Home**, and the balance chart and suggestions come to life.

---

## How it's organized

```
App/
  PlateApp.swift                 @main, SwiftData container, tab navigation
Models/
  FoodGroup.swift                Pyramid groups: names, icons, variety targets
  FoodItem.swift                 SwiftData model: one acceptable/safe food
  IntakeEntry.swift              SwiftData model: a log of something eaten
Services/
  FoodGroupClassifier.swift      Maps USDA categories → a food group
  FoodSearchService.swift        USDA FoodData Central search + live search model
  SuggestionEngine.swift         Pure logic: what to suggest next + balance chart data
  ReminderManager.swift          Weekly "check your foods" local notification
Views/
  HomeView.swift                 Balance chart, last eaten, suggestion, weekly nudge
  FoodGroupBreakdownChart.swift  Donut chart (Swift Charts)
  SearchAddView.swift            Search foods and add them to your list
  AcceptableFoodsView.swift      Manage / reclassify / rest / remove your foods + reminder settings
  SuggestionView.swift           The "gentle idea" card
  LogIntakeView.swift            Quick "I ate this" sheet
Support/
  Theme.swift                    Calm palette, group colors, reusable Card
PlateTests/
  SuggestionEngineTests.swift
  FoodGroupClassifierTests.swift
```

### The suggestion logic (the heart of it)

`SuggestionEngine` looks at the last 7 days of logged intake, works out each food group's share, compares it to a gentle target, and offers an **acceptable** food from whichever group is furthest *below* target. It excludes the last thing eaten (for variety), skips muted ("resting") foods, and only ever picks from foods you've added. Within a group it prefers the food you've had least recently, so your whole list rotates. "Another idea" passes over the current pick. It never scolds you for eating "too much" of anything; it only ever adds.

`SuggestionEngine` and `FoodGroupClassifier` are Foundation-only, so they're easy to unit test and tune.

---

## Design choices for this audience (please keep these in mind as you extend it)

These aren't decoration. For an ARFID / autistic user base they're the point:

- **Additive, never restrictive.** ARFID is usually about eating *enough* and *widening* range, not cutting back. Every suggestion adds variety; nothing is ever labeled bad, forbidden, or a failure. There is deliberately **no calorie counting or weight framing** anywhere.
- **Safe foods stay sacred.** Suggestions only come from the user's own list. You can *rest* a food ("not today") without deleting it, so there's no pressure to eat anything specific.
- **Gentle, low-stimulation UI.** Soft, low-saturation colors; no red "error" coloring around food (even "Remove" is gray); no notification sound; generous spacing; a predictable, uncluttered layout.
- **Every prompt has an easy out.** The weekly nudge and the suggestions are invitations, always dismissible.

If you take this toward real users, it's worth running the copy and flow past an ARFID clinician or occupational therapist. Small wording choices land very differently for this population, and a professional can catch things a generic review won't.

---

## Good next steps

- **Barcode scanning** via Open Food Facts (great for packaged "safe brand" items). Pairs well with VisionKit/AVFoundation.
- **Portion / "how much" tracking** if you want richer balance than counts.
- **Sensory tags** (crunchy, smooth, warm, beige…). These often predict acceptance better than food group for ARFID, and could power smarter suggestions.
- **Widgets / Live Activity** for a one-tap "what next?" from the Home Screen.
- **iCloud sync.** SwiftData supports CloudKit with a small config change.
- **Caregiver / clinician export** of the food list and history (PDF or share sheet).

---

## A note on scope

This is a working MVP scaffold, not a finished product. The pieces are all here and wired together: acceptable-foods list, last-eaten tracking, food-database search with live results, food-group balance on the home screen, and weekly review nudging. The suggestion algorithm and the category→group classifier are intentionally simple and easy to tune; they're the first places you'll likely want to iterate.
