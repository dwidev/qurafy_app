# AGENTS.md — Qurafy Flutter App

This file is read automatically by AI coding assistants (Claude Code, Cursor, Codex, etc.) at the start of every session working on this project. Its contents are fixed rules — not suggestions — and must be followed every time code is generated or modified.

---

## 1. Project Context

Qurafy is a mobile SaaS app for a Quran-reading workflow that helps users complete a full Khatam (finishing the Quran). Core MVP feature: **Khatam Plan** (a daily reading schedule toward a khatam target).

Reference documents (all under `docs/` — read these first before starting work):

- `docs/prd-mvp.md` — product requirements, domain model, business rules
- `docs/design-system.md` — all color/spacing/typography tokens, component specs
- `docs/flutter-clean-architecture.md` — detailed folder structure & layer guidelines
- `docs/flutter-tech-stack.md` — tech stack specifications, BLoC pattern, Injectable DI, Dio, and error handling
- `docs/roadmap.md` — phased implementation roadmap and checklists
- `docs/api-contract.md` — single source of truth for API endpoints, payloads, and error codes

Stack: Flutter (mobile) · BLoC (`flutter_bloc`) · Injectable + GetIt (DI) · Dio (networking) · go_router (navigation).

---

## 2. Architecture — Mandatory, Non-Negotiable

This project uses **Clean Architecture, per-feature**:

```
lib/core/                          # shared: router, theme, network, di (injectable), storage, primitive widgets
lib/features/<feature_name>/
  ├── presentation/pages/          # 1 file = 1 screen
  ├── presentation/widgets/        # widgets specific to this feature
  ├── presentation/bloc/           # state management (@injectable Bloc, Event, State)
  ├── domain/entities/
  ├── domain/repositories/         # abstract class/interface
  ├── domain/usecases/             # pure business logic (@injectable returning Either<Failure, T>)
  └── data/
      ├── models/                  # response & domain model representations
      │   └── requests/            # request DTOs with fromDomain & toJson
      ├── datasources/             # remote & local data sources
      └── repositories/            # repo impl (@LazySingleton(as: Repo))
```

**Hard rules:**

1. **One screen = one file**, under `features/<feature>/presentation/pages/`. If asked to build more than one screen in a single request, create separate files for each — never merge them into one file with multiple sections, even if the final look seems simple enough to combine.
2. Every new screen **must be registered as a route** in `core/router/app_router.dart` using **go_router** (`GoRoute`) — this is the only routing package used in this project; don't introduce another navigation library or fall back to ad-hoc `Navigator.push`. No screen without a route.
3. **Widget placement — global vs per-feature:**
   - `lib/core/widgets/` → design-system primitives (Button, Card, Chip, Input, Bottom Sheet, Progress Indicator — see `docs/design-system.md` §7) OR any widget already used by 2+ features. Prefix class names with `Qf` (e.g. `QfButton`, `QfCard`).
   - `features/<feature>/presentation/widgets/` → widgets used by exactly one feature. Descriptive name, no `Qf` prefix (e.g. `TodayScheduleCard`).
   - Never import a widget from one feature's folder into another feature. If something needs to be shared, move it into `core/widgets/` instead of cross-importing.
4. `domain/` is pure Dart — it must never import Flutter, Dio, or any HTTP package.
5. `presentation/` may only talk to `domain/` via **BLoC / Cubit**. Direct invocation of UseCases inside UI widgets or pages (e.g. `getIt<UseCase>()(...)`) is **STRICTLY FORBIDDEN**. UI components (`pages/`, `widgets/`) must only dispatch events to BLoC (`context.read<Bloc>().add(...)`) and consume state (`BlocBuilder`, `BlocListener`, `BlocConsumer`).
6. **Data Layer & API Contract Standards (Mandatory)**:
   - `RemoteDataSource` must be **pure HTTP I/O** — strictly no caching state, no model mutation logic, and no stream orchestration.
   - All mutation requests (`POST`/`PUT`/`PATCH`) must use dedicated **Request Models (DTOs)** under `data/models/requests/` (e.g. `CreatePlanRequestModel.fromDomain(params).toJson()`) instead of ad-hoc inline Maps in DataSource.
   - Deserialization (`fromJson`) in Models must strictly adhere to field names in `docs/api-contract.md` without loose fallback guessing (no arbitrary snake_case aliases or undocumented key fallbacks).
   - In-memory caching and reactive streams must be managed in the `Repository` or `LocalDataSource` operating on domain Entities (`copyWith`), not in `RemoteDataSource`.
7. Khatam Plan business logic (schedule generation, boundary checks, regenerate) **must** have unit tests under `test/features/khatam/domain/` — this logic must never ship without tests (see PRD §7: Business Rules).
8. State management & DI: **BLoC (`flutter_bloc` + `equatable`)** dan **Injectable (`injectable` + `get_it`)** — gunakan anotasi `@injectable`, `@lazySingleton`, dan jalankan `build_runner` untuk dependency injection; dilarang mencampur Riverpod/Provider/GetX. Domain logic and calculations must live in `domain/` (usecases or pure utilities), never embedded as inline formulas in UI widgets.
9. **Skills Reference Rule (Mandatory)**: Selalu baca dan patuhi instruksi dari skill yang terpasang di `~/.codex/skills/` atau `~/.agents/skills/` yang relevan dengan task yang sedang dikerjakan (contoh: `flutter-clean-arch`, `flutter`, `dart-flutter-patterns`, `antislop-code`, `antislop-ui`, `accessibility-a11y`, `strix`, dll.) sebelum membuat kode, review, atau refactoring.
10. **Type Safety for TextStyle (Mandatory)**: Selalu gunakan tipe `double` eksplisit dengan desimal untuk semua properti `fontSize` di `TextStyle` atau `copyWith` (contoh: `fontSize: 14.0`, bukan integer `fontSize: 14`). Memberikan integer `int` menyebabkan runtime crash `type 'int' is not a subtype of type 'double?' of 'fontSize'`.
11. Please run `dart format lib test` after creating or modifying any code.

---

## 3. Design System — Mandatory, No Visual Improvisation

All visual values **must** reference the tokens in `docs/design-system.md`, never hardcoded:

- **Palette: white–black–green only.** `paper #FAFAFA`, `ink #0A0A0A`, `accent #16A34A`. Do NOT introduce new colors (including red for error/danger states — a "missed" status still uses neutral gray, not red) unless explicitly asked.
- **Cards**: thin border (`edgeSoft` 1px) + very soft shadow (`0 1px 2px rgba(0,0,0,0.04)`) — never a heavy shadow.
- **Gradients**: allowed in only one element per screen (the hero banner), a 135deg diagonal from pale green to white. Never used on other cards, buttons, or full-screen backgrounds.
- **Fonts**: sans-serif for all UI text. Serif (Lora/`font-voice`) is ONLY for the "Qurafy" wordmark and plan titles in the hero banner — nowhere else.
- **Icons**: line/outline style (Lucide), consistent stroke, no fill except to mark an active state.
- If `docs/design-system.md` doesn't cover the case you're working on (a new component), **stop and ask first** — don't guess or invent a new style on your own.

---

## 4. Domain Rules — Follow the PRD, Don't Assume

The following business rules live in `docs/prd-mvp.md` §7 and `docs/api-contract.md`, and **must** be reflected in code (not just the UI):

1. A user may have only 1 `active` KhatamPlan at any given time.
2. A user can only mark completion for content that falls within that day's schedule (hard boundary) — this validation must live in the domain layer, not just be prevented in the UI.
3. Schedule status has only 2 persisted values: `completed`/`missed` — don't add another status without discussing it first.
4. Regenerating a plan NEVER deletes existing reading history.
5. The backend is the source of truth for status/progress — Flutter must not optimistically store completion state without confirmation from the API response.

If any instruction appears to contradict the rules above, **ask for confirmation first** before implementing — don't assume a core rule has changed.

---

## 5. Expected Way of Working

- **Don't generate large amounts of code in one leap** for a feature whose scope isn't yet clear. For any task spanning more than one screen/feature, first produce a short plan (list of files to be created/changed) before writing code, so direction can be corrected before too much code has been written.
- If a single prompt mentions more than one screen/feature, **split the work explicitly** (one file per screen, one route per screen) — don't collapse it into a single deliverable just to look "done" faster.
- **Check relevant skills first** (`~/.codex/skills/` / `~/.agents/skills/`) to align code generation with project-installed best practices.
- If any part of the requirement is ambiguous, ask — don't fill in unwritten assumptions that aren't in the PRD/design system/API contract.
- After creating/changing files, briefly list which files were affected (so structural consistency can be checked) — no need to re-explain the code line by line.

---

## 6. Not Allowed Without Confirmation

- Adding a new dependency/package outside what's listed in `docs/flutter-tech-stack.md` (Flutter, Dio, flutter_bloc, injectable, get_it, fpdart, flutter_secure_storage, etc.).
- Changing the core folder structure (`core/`, `features/`) without discussion.
- Merging two different features/domains into one folder (e.g., putting Khatam logic inside the `home/` folder).
- Introducing new colors/visual styles outside `docs/design-system.md`.
- Changing the business rules in §4 above.
