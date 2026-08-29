# Qurafy — Flutter Clean Architecture Structure

This structure serves as a standing instruction for AI coding assistants (Claude Code, Cursor, etc.) — paste the "Prompt Template" section at the start of every request when asking for a new feature, so pages that should stay separate never get merged.

---

## 1. Clean Architecture Principle (3 layers, per-feature)

```
Presentation → Domain → Data
   (UI/state)   (business rule)  (API/DB)
```

- **Presentation** knows about Domain, but not about Data.
- **Domain** knows about no one — pure Dart, no Flutter/HTTP dependency.
- **Data** implements the contracts (interfaces) defined by Domain.

Every **feature** (auth, khatam, read, settings) has these 3 layers on its own — not split by layer at the top level, but by feature first, then by layer inside it. This is what makes 1 feature =flutter-clean-architecture.md 1 self-contained folder, and prevents the AI from "merging" pages that belong to different features.

---

## 2. Folder Structure

```
lib/
├── main.dart
├── core/
│   ├── router/                  # GoRouter config — the ONE source of truth for all routes
│   │   └── app_router.dart
│   ├── theme/
│   │   ├── app_colors.dart      # tokens from design-system.md §2
│   │   ├── app_typography.dart  # tokens from §3
│   │   ├── app_spacing.dart     # tokens from §4
│   │   └── app_theme.dart
│   ├── network/
│   │   └── dio_client.dart
│   ├── widgets/                          # GLOBAL widgets — used across 2+ features
│   │   ├── buttons/
│   │   │   └── qf_button.dart            # variants: primary, secondary, ghost, destructive (§7.1)
│   │   ├── cards/
│   │   │   ├── qf_card.dart              # flat & elevated card (§7.2)
│   │   │   └── qf_hero_banner.dart       # hero gradient banner (§7.7)
│   │   ├── inputs/
│   │   │   └── qf_select.dart            # input & select (§7.3)
│   │   ├── chips/
│   │   │   └── qf_chip.dart              # neutral & status chip/badge (§7.4)
│   │   ├── sheets/
│   │   │   └── qf_bottom_sheet.dart      # bottom sheet & dialog wrapper (§7.5)
│   │   ├── progress/
│   │   │   └── qf_progress_bar.dart      # progress indicator (§7.6)
│   │   └── nav/
│   │       └── qf_bottom_nav.dart        # bottom navigation bar
│   └── constants/
│
├── features/
│   ├── auth/
│   │   ├── presentation/
│   │   │   ├── pages/
│   │   │   │   └── login_page.dart          # 1 file = 1 screen
│   │   │   ├── widgets/                      # widgets specific to this feature only, NOT used elsewhere
│   │   │   │   └── login_ayah_marquee.dart   # example: scrolling ayah marquee, only used on login
│   │   │   └── providers/ (or bloc/)
│   │   ├── domain/
│   │   │   ├── entities/
│   │   │   ├── repositories/                 # abstract class (interface)
│   │   │   └── usecases/
│   │   └── data/
│   │       ├── models/
│   │       ├── datasources/
│   │       └── repositories_impl/
│   │
│   ├── home/
│   │   ├── presentation/
│   │   │   ├── pages/home_page.dart          # dashboard ONLY
│   │   │   └── widgets/
│   │   │       └── today_focus_card.dart     # specific to the dashboard, not used in khatam
│   │   │
│   ├── khatam/
│   │   ├── presentation/
│   │   │   ├── pages/
│   │   │   │   ├── khatam_plan_page.dart            # khatam planner ONLY
│   │   │   │   ├── create_plan_page.dart
│   │   │   │   └── plan_detail_page.dart
│   │   │   └── widgets/
│   │   │       ├── today_schedule_card.dart          # specific to khatam, distinct from today_focus_card in home
│   │   │       ├── plan_timeline_list.dart
│   │   │       ├── consistency_heatmap.dart
│   │   │       └── regenerate_confirm_sheet.dart
│   │   ├── domain/
│   │   └── data/
│   │
│   ├── read/
│   │   └── presentation/pages/reader_page.dart
│   │
│   └── settings/
│       └── presentation/pages/settings_page.dart
```

---

## 3. Routing — GoRouter

This project uses **[go_router](https://pub.dev/packages/go_router)** as the only routing solution — no `Navigator.push` scattered across the codebase, no other routing package mixed in.

- All routes are declared in **one file**: `core/router/app_router.dart`.
- Each feature exposes its own route path as a constant, then registers it centrally — don't hardcode route strings inline elsewhere.
- Use **named routes** (`name:`) instead of raw path strings when navigating, so refactors don't silently break links.
- Nested/child routes (e.g. `khatam/:planId`) live under their parent route, keeping the URL structure close to the feature hierarchy.

Example shape of `app_router.dart`:

```dart
final goRouter = GoRouter(
  initialLocation: '/home',
  routes: [
    GoRoute(
      path: '/login',
      name: 'login',
      builder: (context, state) => const LoginPage(),
    ),
    GoRoute(
      path: '/home',
      name: 'home',
      builder: (context, state) => const HomePage(),
    ),
    GoRoute(
      path: '/khatam',
      name: 'khatamPlan',
      builder: (context, state) => const KhatamPlanPage(),
      routes: [
        GoRoute(
          path: 'create',
          name: 'createPlan',
          builder: (context, state) => const CreatePlanPage(),
        ),
        GoRoute(
          path: ':planId',
          name: 'planDetail',
          builder: (context, state) => PlanDetailPage(
            planId: state.pathParameters['planId']!,
          ),
        ),
      ],
    ),
  ],
);
```

Rule tie-in: because §2's hard rule says _"every new screen must be registered as a route,"_ GoRouter's declarative route list makes that omission visually obvious — a new page file with no matching `GoRoute` entry is an easy review catch, for both humans and the AI itself.

---

## 4. Widget Placement Rules — Global vs Per-Feature

There are 2 places for UI widgets, and they **must never be swapped**:

| Location                                | When to use it                                                                                                                                                 | Name prefix                            | Example                                                 |
| --------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------- | ------------------------------------------------------- |
| `lib/core/widgets/`                     | A widget **used by 2 or more features**, OR a design-system primitive from `design-system.md` §7 (Button, Card, Chip, Input, Bottom Sheet, Progress Indicator) | `Qf`                                   | `QfButton`, `QfCard`, `QfChip`, `QfBottomSheet`         |
| `features/<name>/presentation/widgets/` | A widget **used by exactly one feature** — a composition of global widgets plus logic/UI specific to that feature                                              | Free-form, descriptive of its function | `TodayScheduleCard` (khatam), `LoginAyahMarquee` (auth) |

**Placement decision (check in order):**

1. Is this a generic design-system primitive (button, card, chip, etc.)? → `core/widgets/`.
2. Is it currently used by more than 1 feature (not "might be someday")? → `core/widgets/`.
3. Otherwise → `features/<feature>/presentation/widgets/`.

**Additional rules:**

- A widget in `features/*/presentation/widgets/` **may** compose/use widgets from `core/widgets/` internally (e.g. `TodayScheduleCard` built from `QfCard` + `QfButton` + `QfProgressBar`) — this is the expected pattern, not duplication.
- Never import a widget from one feature's folder into another feature (e.g. `features/home/presentation/widgets/x.dart` imported by `features/khatam/`). If it needs to be shared, **move** it into `core/widgets/` — don't just cross-import it.
- File and class names under `features/*/widgets/` should reflect their originating feature when there's a naming-collision risk across features (example above: `today_focus_card.dart` in `home/` vs `today_schedule_card.dart` in `khatam/` — two different cards even though the concept is similar; don't force them into one shared widget when their content needs genuinely differ).

---

## 5. Why This Prevents "2 Pages Becoming 1"

1. **1 file = 1 screen, explicit file names.** `home_page.dart` and `khatam_plan_page.dart` are 2 different files in 2 different feature folders — the AI has no reason to merge them unless explicitly asked to.
2. **Routing is centralized in one place** (`app_router.dart`) — as soon as there are 2 screens, there must be 2 route entries. This forces the AI to make a navigation decision instead of stacking sections.
3. **Domain layer is separated per feature** — `khatam/domain` must not be mixed into `home/domain`. If the AI tries to merge business logic, the structure itself "rejects" it because there's no natural place for it.

---

## 6. Prompt Template — Paste at the Start of Every AI Request

```
This project uses Clean Architecture with the following structure:
lib/core (shared: router, theme, network, primitive widgets)
lib/features/<feature_name>/{presentation,domain,data}

Mandatory rules:
1. Every screen = a separate file under features/<feature>/presentation/pages/
2. NEVER merge two different screens into one file, even if requested in a single prompt
3. Every new screen MUST be registered as a new GoRoute in core/router/app_router.dart (routing package: go_router only — no other navigation package, no ad-hoc Navigator.push)
4. Widgets: design-system primitives (button/card/chip/input/etc.) OR used by 2+ features → core/widgets/, prefixed "Qf" (e.g. QfButton, QfCard). Widgets used by only 1 feature → features/<feature>/presentation/widgets/, descriptive name without the Qf prefix (e.g. TodayScheduleCard)
5. NEVER import a widget from another feature's folder — if it needs to be shared, move it to core/widgets/ first
6. Domain logic (business rules) must not talk to Flutter widgets/HTTP directly — only through usecases & repository interfaces
7. If I ask for "screen A and screen B", build 2 separate files + 2 separate routes, not one screen with 2 sections

Now build: [your request here]
```

---

## 7. State Management

Recommendation: **Riverpod** (more explicit about dependency injection between layers, a good fit for Clean Architecture) or **BLoC** (if the team is more familiar with event-driven patterns). Both are valid — pick one and stay consistent across the whole project; don't mix them.

Pattern per feature:

```
features/khatam/presentation/providers/
├── khatam_plan_provider.dart     # state + usecase-calling logic
└── today_schedule_provider.dart
```

---

## 8. Checklist Before Generating a New Feature

- [ ] Have you settled on the feature name (folder) — is it not actually part of an existing feature?
- [ ] Do you know whether this needs 1 screen or more than 1?
- [ ] If more than 1 screen → have you prepared a route name for each?
- [ ] For each widget used: is it a design-system primitive or used by 2+ features → `core/widgets/`? Specific to 1 feature → `features/<feature>/presentation/widgets/`?
- [ ] No cross-feature widget imports?
