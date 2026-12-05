# AGENTS.md — Qurafy Flutter App

AI coding assistant (Claude Code, Cursor, Codex, etc.) read this file auto at start of every session on this project. Contents = fixed rules, not suggestions. Must follow every time code made or changed.

---

## 1. Project Context

Qurafy = mobile SaaS app. Quran-reading workflow. Help user finish full Khatam (whole Quran). Core MVP feature: **Khatam Plan** (daily reading schedule toward khatam target).

Reference docs (all under `docs/` — read first before work):

- `docs/prd-mvp.md` — product reqs, domain model, biz rules
- `docs/design-system.md` — all color/spacing/typography tokens, component specs
- `docs/flutter-clean-architecture.md` — detail folder structure & layer guidelines
- `docs/flutter-tech-stack.md` — tech stack specs, BLoC pattern, Injectable DI, Dio, error handling
- `docs/roadmap.md` — phased implementation roadmap + checklists
- `docs/api-contract.md` — single source of truth for API endpoints, payloads, error codes

Stack: Flutter (mobile) · BLoC (`flutter_bloc`) · Injectable + GetIt (DI) · Dio (networking) · go_router (navigation).

---

## 2. Architecture — Mandatory, Non-Negotiable

Project use **Clean Architecture, per-feature**:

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

1. **One screen = one file**, under `features/<feature>/presentation/pages/`. Ask build >1 screen in one request → make separate file each. Never merge into one file with many sections, even if final look seem simple enough to combine.
2. Every new screen **must** register as route in `core/router/app_router.dart` with **go_router** (`GoRoute`) — only routing pkg in project. No other nav lib, no ad-hoc `Navigator.push`. No screen without route.
3. **Widget placement — global vs per-feature:**
   - `lib/core/widgets/` → design-system primitives (Button, Card, Chip, Input, Bottom Sheet, Progress Indicator — see `docs/design-system.md` §7) OR widget already used by 2+ features. Prefix class name with `Qf` (e.g. `QfButton`, `QfCard`).
   - `features/<feature>/presentation/widgets/` → widget used by exactly 1 feature. Descriptive name, no `Qf` prefix (e.g. `TodayScheduleCard`).
   - Never import widget from one feature folder into another feature. Need share → move to `core/widgets/`, no cross-import.
4. `domain/` = pure Dart. Never import Flutter, Dio, or any HTTP pkg.
5. `presentation/` talk to `domain/` only via **BLoC / Cubit**. Direct UseCase call inside UI widget or page (e.g. `getIt<UseCase>()(...)`) = **STRICTLY FORBIDDEN**. UI components (`pages/`, `widgets/`) only dispatch event to BLoC (`context.read<Bloc>().add(...)`) and consume state (`BlocBuilder`, `BlocListener`, `BlocConsumer`).
6. **Data Layer & API Contract Standards (Mandatory)**:
   - `RemoteDataSource` = **pure HTTP I/O** — no cache state, no model mutation logic, no stream orchestration.
   - All mutation request (`POST`/`PUT`/`PATCH`) use dedicated **Request Models (DTOs)** under `data/models/requests/` (e.g. `CreatePlanRequestModel.fromDomain(params).toJson()`), no ad-hoc inline Map in DataSource.
   - Deserialization (`fromJson`) in Models strictly follow field names in `docs/api-contract.md`. No loose fallback guess (no arbitrary snake_case alias, no undocumented key fallback).
   - In-memory cache + reactive streams managed in `Repository` or `LocalDataSource` on domain Entities (`copyWith`), not `RemoteDataSource`.
7. Khatam Plan biz logic (schedule gen, boundary checks, regenerate) **must** have unit tests under `test/features/khatam/domain/` — never ship this logic without tests (see PRD §7: Business Rules).
8. State mgmt & DI: **BLoC (`flutter_bloc` + `equatable`)** and **Injectable (`injectable` + `get_it`)** — use `@injectable`, `@lazySingleton` annotations, run `build_runner` for DI. Mixing Riverpod/Provider/GetX forbidden. Domain logic + calculations live in `domain/` (usecases or pure utilities), never inline formula in UI widget.
9. **Skills Reference Rule (Mandatory)**: Always check + follow instructions from relevant skill installed at `.claude/skills/` before write code, review, or refactor — particularly `flutter-clean-arch`, `flutter-apply-architecture-best-practices`, `dart-flutter-patterns`, `clean-architecture`, `flutter`, `flutter-dio`, `flutter-use-http-package`, `flutter-implement-json-serialization`, `antislop-code`, `antislop-ui`, `antislop-layoutmobile`, `accessibility-a11y`, `sqlite-on-the-ui-thread`, `caveman-review`, `caveman-commit`, `find-security-vulnerabilities-in-code`, and `ci-security-scanning-with-strix` for CI/dependency scanning, or `penetration-testing-with-strix` / `fix-security-vulnerabilities-with-strix` when doing security review or hardening work.
10. **Type Safety for TextStyle (Mandatory)**: Always use explicit `double` type with decimals for all `fontSize` in `TextStyle` or `copyWith` (e.g. `fontSize: 14.0`, not integer `fontSize: 14`). Pass `int` → runtime crash: `type 'int' is not a subtype of type 'double?' of 'fontSize'`.
11. After create or change any code: run `dart format lib test`, then `flutter analyze`, fix all warning/error, then run relevant unit tests. Task done only after.
12. **Comment Placement (Mandatory)**: No inline comment inside a function, method, or constructor body. All explanation belongs in the doc comment above the function, method, or class — never between statements. A doc comment must be enough to understand the block without reading its body. Inline comments are tolerated only for an empty `catch` block that would otherwise look like a mistake (e.g. `} catch (_) {}` → `} catch (_) {\n  // why ignored\n}`), and nowhere else.

---

## 3. Design System — Mandatory, No Visual Improvisation

All visual values **must** reference tokens in `docs/design-system.md`, never hardcoded:

- **Palette: white–black–green only.** `paper #FAFAFA`, `ink #0A0A0A`, `accent #16A34A`. Do NOT add new colors (incl. red for error/danger states — "missed" status still neutral gray, not red) unless asked explicit.
- **Cards**: thin border (`edgeSoft` 1px) + very soft shadow (`0 1px 2px rgba(0,0,0,0.04)`) — never heavy shadow.
- **Gradients**: dua keluarga saja. (1) **Hero banner terang** `heroGradientStart → heroGradientEnd` (135deg) — 1 per layar, di puncak halaman. (2) **Kartu Khatam gelap** `planSurfaceStart → planSurfaceEnd` via `QfPlanSurface` — kartu target Khatam (dashboard hero, sheet recovery/ubah target) dan massa khatam di layar buat rencana. **Maksimum satu massa gelap per layar** (fokal point tunggal). Di luar itu **flat**: kartu biasa, tombol, chip, progress bar.
- **Form labels**: sentence-case, jangan uppercase ber-tracking (`NAMA PLAN` → `Nama rencana`). Uppercase + letter-spacing lebar adalah ciri default AI. Pemisah section pakai ruang, bukan garis/kotak tambahan.
- **Fonts**: sans-serif for all UI text. Serif (Lora/`font-voice`) ONLY for "Qurafy" wordmark + plan titles in hero banner — nowhere else.
- **Icons**: line/outline style (Lucide), consistent stroke, no fill except to mark active state.
- If `docs/design-system.md` not cover the case (new component) → **stop, ask first**. No guess, no invent new style on own.

---

## 4. Domain Rules — Follow the PRD, Don't Assume

These biz rules live in `docs/prd-mvp.md` §7 and `docs/api-contract.md`, and **must** show in code (not just UI):

1. 1 user = max 1 `active` KhatamPlan at any time.
2. User only mark completion for content inside that day's schedule (hard boundary) — validation must live in domain layer, not just blocked in UI.
3. Schedule status = only 2 persisted values: `completed`/`missed` — no other status without discuss first.
4. Regenerate plan NEVER delete existing reading history.
5. Backend = source of truth for status/progress — Flutter must not optimistically store completion state without API response confirm.

If any instruction appear contradict rules above → **ask confirm first** before implement. No assume core rule changed.

---

## 5. Commands

- Run app: `flutter run`
- Run all tests: `flutter test` — **hanya bila diminta owner** (lihat §5.1)
- Run static analysis: `flutter analyze`
- Format code: `dart format lib test`
- Generate DI / build_runner outputs: `dart run build_runner build --delete-conflicting-outputs`
- Install dependencies: `flutter pub get`

### 5.1 Verifikasi setelah perubahan (wajib)

- **Test per scope, bukan seluruh suite.** Setelah mengubah sesuatu, jalankan hanya file test yang menyentuh area itu, mis. `flutter test test/features/khatam test/core/network`. `flutter test` tanpa argumen memakan ~7 menit dan baru dijalankan kalau owner memintanya.
- **Jangan menunggu CI.** Setelah push/PR, laporkan dan lanjut. Hasil CI diperiksa hanya bila owner meminta atau bila ada kegagalan yang dilaporkan GitHub.
- `flutter analyze` tetap dijalankan setiap kali, dan menunggu `flutter test` hanya untuk scope yang berubah.

---

## 6. Expected Way of Working

- **No big code dump in one leap** for feature with unclear scope. Task span >1 screen/feature → first make short plan (list files create/change) before write code, so direction fixable before too much code written.
- One prompt mention >1 screen/feature → **split work explicit** (1 file per screen, 1 route per screen). No collapse into single deliverable just to look "done" faster.
- **Check relevant skills first** (see §2.9) — align code generation with project-installed best practices.
- Requirement ambiguous → ask. No fill unwritten assumptions not in PRD/design system/API contract.
- After create/change file: brief list of files touched (so structure consistency checkable). No need re-explain code line by line.

---

## 7. Git & Commit Rules — Mandatory

1. **Never run `git push`** without explicit user confirm — local stage + commit fine, but push to any remote → ask first.
2. **Never run `git push --force` / `git push -f`** under any circumstance, even asked casual — always confirm explicit + explain consequences before do.
3. Commit messages follow **Conventional Commits** format: `<type>(<scope>): <description>` — e.g. `feat(khatam): add plan regeneration usecase`, `fix(auth): handle expired token on login`. Allowed types: `feat`, `fix`, `refactor`, `test`, `docs`, `chore`, `style`.
4. Commits scoped + atomic — no bundle unrelated changes (e.g. UI fix + new feature) in one commit.
5. Never commit generated files that belong in gitignore (`.g.dart`, `.freezed.dart` build_runner outputs, `.env`, secrets) — check `.gitignore` before staging if unsure.
6. Never amend or rebase commits already pushed to shared branch (`main`, `development`) without explicit confirm.
7. Before commit: ensure `dart format`, `flutter analyze`, relevant unit tests pass (see §2.11) — no commit code that fail these checks.

---

## 8. Not Allowed Without Confirmation

- Add new dependency/package outside list in `docs/flutter-tech-stack.md` (Flutter, Dio, flutter_bloc, injectable, get_it, fpdart, flutter_secure_storage, etc.).
- Change core folder structure (`core/`, `features/`) without discussion.
- Merge 2 different features/domains into one folder (e.g. Khatam logic inside `home/` folder).
- Introduce new colors/visual styles outside `docs/design-system.md`.
- Change biz rules in §4 above.
- Any `git push` or `git push --force` (see §7).

<!-- antislop:start -->
## antislop
For UI, copy, people, mobile layout, or code comments work, read `antislop.md` (core) and then the skill for the task:
- UI / visual: `skills/antislop-ui/SKILL.md`
- Copy & text: `skills/antislop-copywriting/SKILL.md`
- People: `skills/antislop-human/SKILL.md`
- Mobile / responsive: `skills/antislop-layoutmobile/SKILL.md`
- Code comments: `skills/antislop-code/SKILL.md`
Before starting, ask the user when antislop applies: during the work, or after it is done.
<!-- antislop:end -->