# Albatross: iPhone Duo plan (booklet concept)

Status: plan only. No code changed, no branch created, nothing built.
Branch: you chose to work on the checked-out branch (`main`), not a feature branch. One commit per phase, local only, no push and no PR unless asked.

## 1. Concept

The phone is the scorecard booklet.

- **Library:** a rolling shelf of covers, one per round.
- **Cover:** tap a cover and it fills the screen. Finished rounds show the score "penciled in" on the cover.
- **Open:** swipe left on the cover to open one page (front 9, then back 9). Unfolding the phone shows both pages as a spread.
- **New round:** "+" adds a new booklet to the shelf.
- **Cover art:** generated from the course logo and name.
- **Players:** one player by default, with extra player rows when needed.

Technical frame:

- The booklet is an ordered page set per round: `[cover, front9, back9]`.
- `visiblePageCount` is 1 at compact width and 2 at regular width.
- Fold and swipe both change the same state: the current page, held above the page view so it survives a size-class change.
- Layout follows size classes and measured width only. No fold posture, no device checks.

## 2. Verified against the installed SDK (Xcode 27.2, iOS 27.2)

| Item | Finding |
|---|---|
| `DeviceHinge`, `onHingeChange`, `reservedRegions(kind:options:)`, `ReservedRegion` | Exist in SwiftUICore, `@available(27.1)`. |
| `DeviceHinge.Status` | A struct with `closed`, `partiallyOpen`, `fullyOpen` statics. `switch` needs a `default`. **There is no hinge angle.** |
| `DeviceHingeContext` | Holds only `hinge: DeviceHinge?`. |
| `topBarPinnedTrailing`, `visibilityPriority`, `axisBehavior`, `presentationPlacement`, `defaultTabBarPlacement` | Exist, `@available(27.0)`, not 27.1. |
| `toolbarVerticalBehavior` | Exists, `@available(27.1)`. |
| `ToolbarOverflowMenu` | Exists. Availability version not yet read. |
| `toolbarVerticalEdge` | **Not found** in SwiftUI or SwiftUICore. Do not use it. |
| `ArrangementView` | Only UIKit has `UIArrangementViewController` and `UISplitArrangement`. No SwiftUI `ArrangementView` found. Not needed for this plan. |
| `ConcentricRectangle` | Exists in SwiftUICore. Candidate for cover corners that follow the display corners without hardcoded radii. Availability not yet read. |

Consequences:

- A cover animation scrubbed by hinge angle is **not possible**. The hinge gives discrete status changes only, so the open animation is triggered by a status change or the size-class change, never scrubbed.
- Gating can use `#available(iOS 27.0, *)` for the toolbar placements. Only the hinge and `reservedRegions` APIs need 27.1. Re-read each signature immediately before using it.
- The deployment target stays 26.2 and the widget stays 18.6, so every use needs `#available` and a fallback.

## 3. Verified facts about the current code

- The prompt's claims hold: scene-based app, no `UIRequiresFullScreen`, no `UIScreen` / `UIDevice` / size-class use, auth is Supabase email and password.
- Line numbers in the prompt are slightly off: the `renderer.scale = 3.0` in `RoundSummaryView` is at line 242.
- **Prompt misses:**
  - `TournamentStandingsView:228` also sets `renderer.scale = 3.0`.
  - `navigationDestination(isPresented:)` is also used in `UserProfileView:87` and `TournamentMatchupView:91`.
  - `.presentationDetents([.medium])` is also used in `ProfileView:500` and `ScannedScorecardReviewView:85`.
- **Correction (Phase 0):** the built app's Info.plist has `UIApplicationSupportsMultipleScenes = true`. It is generated from `INFOPLIST_KEY_UIApplicationSceneManifest_Generation = YES`, so it is not visible in the project file. Multi-window is therefore reachable today, which makes Phase 6 more urgent.
- `ScorecardView` holds `@State var round`, a copy taken at creation. It goes stale if the round is edited elsewhere.
- `LiveActivityManager` holds one activity and ends the old one when a different round starts. `ScorecardView.onAppear` starts it.
- `Round` has one `scores: [Int?]`. It already stores `courseLogoFilename`, `coursePars`, `courseHandicaps` and `courseYardages`.
- Persistence is local JSON (`rounds.json`) plus Supabase. `RoundRow` maps explicit snake_case columns, so a new field needs a new column or a JSON column.
- `syncFromCloud` only adds missing rounds; it never updates existing ones.

## 4. Decisions made

| # | Decision |
|---|---|
| 1 | The booklet concept replaces the `NavigationSplitView` plan in prompt Phase 3.2. One `NavigationStack` at both widths. **Confirm this overrides the written prompt.** |
| 2 | Swipe left on the cover opens one page. Scoring works on the outer display. |
| 3 | Covers are generated procedurally from the logo and name. Photos are design references for templates, not training data. |
| 4 | Score is penciled into the cover (handwriting font, slight tilt, graphite tone). |
| 5 | One player by default, extra players supported. Own phase, after a schema decision. |
| 6 | Hinge is for effects only: a crease shade and a haptic on status change. |

## 5. Still open

1. **Tournaments:** in or out of the booklet navigation? Default: untouched, revisit after the library works.
2. **Live Activity start:** move it from `onAppear` to the first score entry? Default: yes.
3. **Spread on a tight inner display:** if two 9-column pages do not fit at the measured width, stack front over back (today's layout).
4. **Multi-player storage:** new Supabase column (jsonb) versus a separate table. Needs your database access.
5. **Division region:** may the spread use `reservedRegions(.division)` to adjust the gutter? This bends "hinge is for effects only". Default: no, and measure two equal pages.

## 6. Phases

Each phase ends with a build, a simulator run on the iPhone Duo, and a report of what passed, failed, or was not tested. Do not claim a result that was not run.

### Phase 0: Project and build
- Create `feature/iphone-duo`.
- Open in Xcode 27.2 (the installed version, not 27.1). Accept Xcode's recommended project updates. Keep the deployment target at 26.2.
- Run Xcode's Duo readiness skill if it exists. List findings and review each by hand.
- Confirm orientations (iPhone: portrait, landscape left and right) and that `UIRequiresFullScreen` is absent.
- Baseline: build app and widget, run on the Duo and iPhone 17 Pro simulators. Create an iPhone 17 Pro simulator, since none is installed.

### Phase 1: Toolbars and the vertical bar
Files (per prompt): `ScorecardsView`, `HomeView`, `ProfileView`, `ScorecardView`, `RoundSummaryView`, `TournamentDetailView`, `EditProfileView`, `EditRoundSheet`, `NewRoundSheet`, `NewTournamentSheet`, `UserSearchView`, `UserProfileView`, `ScannedScorecardReviewView`, `ScoreInputView`.
- Icon-only buttons become `Label("Title", systemImage:)` with accessibility labels.
- Text-only Cancel, Done and Save get `xmark` and `checkmark` icons.
- Keep `.cancellationAction` for close. Main confirm goes to `.topBarPinnedTrailing` behind `#available(iOS 27.0, *)`, falling back to the current placement.
- `.visibilityPriority(.high)` on "New Round" and other frequent actions.
- Report on the pinned "Finish Round" button: keep inside the safe area, and say whether a toolbar placement is better.
- No `toolbarVerticalBehavior(.disabled)` anywhere.

### Phase 2: Accessibility and robustness
- `ScorecardsView:211`: replace the fixed `inProgress.count * 72` list height with content-driven sizing.
- `@ScaledMetric` for the 56 pt label column and 36 pt cells where the layout breaks at AX sizes.
- Accessibility labels on icon-only controls.
- `ClaudeAPIClient.compress` (~line 77): set the renderer format scale to 1.
- Replace `renderer.scale = 3.0` in `RoundSummaryView` and `TournamentStandingsView` with `displayScale`.
- Verify AX5 on the outer display in landscape.

### Phase 3: The booklet
Replaces prompt Phase 3 items 1, 2 and 4. Items 3, 5, 6 and 7 are folded in below.

**3a. Root navigation**
- Migrate `ContentView` to the `Tab` API with `.tabViewStyle(.sidebarAdaptable)`, keeping the `selectedTab` binding and deep links.
- `.defaultTabBarPlacement(.sidebar)` behind `#available(iOS 27.0, *)`.
- Check on the simulator how the sidebar tab style looks with the library inside it.

**3b. Library** (`ScorecardsView` rewrite)
- A horizontal paging `ScrollView` of covers with `scrollTargetBehavior` and a `scrollTransition` tilt.
- Selection-driven `NavigationStack` using a single `RoundDestination` value, replacing `navigateToScorecard`, `navigateToSummary`, `activeRound` and `finishedRound`.
- Convert the other boolean destinations (`UserProfileView`, `TournamentMatchupView`) only if touching them is needed.
- "+" adds a new booklet. Sorting, swipe-to-delete and the context-menu edit move to the cover.
- Deep links keep working: `pendingRoundID` sets the selection and opens the page holding the next empty hole. `pendingNewRound` presents the new-round sheet.
- Column and cover count come from measured width via `onGeometryChange`, never from `onAppear`.

**3c. Booklet pages** (`ScorecardView` becomes the page host)
- Pages `[cover, front9, back9]`, with the current page held above the view.
- Compact: one page, with paging and a page-flip tilt.
- Regular: pages 1 and 2 as a spread. If the width is too tight, stack front over back.
- Read the round from the store by ID so edits elsewhere are not lost (fixes the stale copy).
- Cap readable width. Score cells use `@ScaledMetric`.
- Delete clears the selection instead of calling `dismiss()`.
- Finish swaps to the summary in place. The zoom transition is kept at compact width only.
- Live Activity starts on the first score entry.
- VoiceOver: "Open scorecard" and "Turn page" actions.
- Notation option: circled birdies and boxed bogeys, as on the printed cards.

**3d. Covers**
- `CourseCoverView` renders a paper stock, the logo, the course name and the date, using a template chosen from two archetypes: cream stock with a top logo, and white stock with a double rounded border and subtitle. Stock colour is sampled from the logo.
- Penciled score: handwriting font, slight tilt, graphite tone, scaled with Dynamic Type, with an accessibility label.
- Render once to an image with `ImageRenderer` (use `displayScale`) and cache it.
- Fallback to the albatross mark when there is no logo.
- Corners via `ConcentricRectangle` if its availability allows, otherwise a continuous container-relative shape. No hardcoded radii.

**3e. Other full-width screens**
- Readable max width or two panes on regular width for Home, Profile, HeadToHead, RoundSummary and SignIn.
- Check the horizontal scrollers in `TournamentListView` (~138), `TournamentDetailView` (~105) and `NewTournamentSheet` (~162) for content sliding under the vertical-bar column, and constrain to the safe area if so.

**3f. Fold effect**
- Behind `#available(iOS 27.1, *)`, use `onHingeChange` to trigger a cover-opening animation and a haptic on status change. It cannot track angle (no angle in the API).
- Fallback is a cross-fade driven by the size-class change.
- Respect Reduce Motion.
- Never use hinge state to decide layout.

### Phase 4: Sheets and the fold
- Verify system sheets, alerts and menus on the book fold and tabletop fold.
- `ScoreInputView` (and the two other `presentationDetents` uses): test at regular width. Consider `.presentationPlacement(.trailing)` behind an availability check so the page stays visible while entering a score.
- Cap `NumberPadView` key size.
- Test `ScorecardScannerView` on closed and open Duo and report problems.
- No custom controls across the fold.

### Phase 5: Live Activity and widgets
- Test the Dynamic Island with `isDynamicIslandLimitedInWidth` true. Shorten `compactTrailing` ("Hole 7", "Thru 18") if it truncates. Never `EmptyView()`.
- `StartRoundWidget`: keep `.systemSmall` and `.systemMedium`. Check StandBy rendering.

### Phase 6: Multi-window (ask before implementing)
- `UIApplicationSupportsMultipleScenes` is already true in the built app, so multi-window is likely reachable now. Confirm on the simulator.
- Note the app-level `@State` (`selectedTab`, `pendingRoundID`, `pendingNewRound`, `appState`), the app-level `willEnterForeground` handler, and double Live Activity starts.
- Offer (a) stay single-window and make that explicit, or (b) move per-window state into per-scene views with `scenePhase`. Wait for your choice.

### Phase 7: Multi-player (own phase, after a schema decision)
- Add an optional list of extra players to `Round`, default empty, with `decodeIfPresent` so existing `rounds.json` still loads.
- `RoundRow` needs a matching column (jsonb). Without it the Supabase upsert would fail. Apply the schema change only with your approval.
- Stats, handicap, tournaments and the Live Activity keep using the primary player.
- The spread gets an "Add player" row like the blank rows on the physical card.

### Phase 8: Tests
- Previews at compact, regular and a very narrow width.
- UI tests on the Duo simulator for tab navigation, starting a round, and entering a score. XCUITest cannot fold the device, so set the posture in the simulator first.
- Sweep the hinge angle gradually in the simulator, not 0 to 180 in one jump (unverified third-party warning).
- Matrix, each row reported as pass, fail or not tested:
  1. Closed, outer display, portrait
  2. Closed, outer display, landscape
  3. Open, inner display, portrait
  4. Open, inner display, landscape
  5. Book fold
  6. Tabletop fold
  7. Split View, Albatross on the left
  8. Split View, Albatross on the right
  9. Two Albatross windows
  10. Fold or unfold mid-task (text input, scroll position, sheets, no duplicated network calls)
  11. Inner FaceTime camera active
  12. RTL language
  13. iPhone 17 Pro, older iPhone and iPad (no regressions)
  14. Physical device (you)
- Extra checks from this concept: unfold mid-swipe and mid-score-entry, VoiceOver page turning, Reduce Motion, deep links (`albatross://round?id=`, `albatross://newround`) at both widths.

## 6a. UI design pass: `/unslop`

All new or reshaped UI goes through the `unslop` skill before it is finalized. That covers the library shelf, covers, booklet pages and spread, penciled score, new-round flow, and the toolbar and sheet changes from Phases 1 and 4.

- **When:** after each UI phase builds and runs, before the phase's commit. Phase 3 gets a pass per sub-phase (3b library, 3c pages, 3d covers).
- **What it checks:** direction drawn from the product itself, then spacing, color, icons, copy, type, layout, details, visuals and motion, in that order.
- **Fit caveat:** the skill is described for React, Tailwind, HTML and CSS, not SwiftUI. Plan: first try it on SwiftUI source directly. If it can't, run it on an HTML mock of the cover, library and spread, then translate the decisions back into SwiftUI by hand. Report which route was used.
- **Constraints that still win:** your ground rules (no custom tab bars or toolbars, no hardcoded sizes or radii, Dynamic Type and Reduce Motion respected) and `CLAUDE.md` (HIG, MVVM, no new dependencies) override any suggestion from the skill.
- **Reference material:** the four scorecard photos are the visual source for the paper, circled birdies and cover archetypes.
- **Reporting:** each phase report lists what the pass changed and what was rejected, and why.

## 6b. Design references (`~/Downloads/Scorecards/`)

Eight images: four JPGs (IMG_0395 to IMG_0398, treated as the photos already shared; not re-opened) and four pasted TIFFs, which I did review. These are the visual source for Phase 3c and 3d.

What the references show:

- **Covers vary widely.** One photo shows twelve covers side by side: tan, navy, pale green, white, burgundy and dark green stocks, with crests, script monograms, a bell, a shell, a flag in grass. This is the target look for the library shelf, including mixed sizes and colors.
- **Cover content pattern:** a logo or crest, the course name in caps or script, and optional small lines for location, founding year, designer or sub-course ("Old Course", "East Course", "Champions Course"). Some have a thin rule, a double rounded border, or corner dots.
- **Corners:** only the free edge is rounded, the spine edge is square. Use a shape that rounds the trailing corners only, not a hardcoded radius.
- **Two interior orientations:**
  - Holes across, players down, pages side by side (Great Waters, TPC Scottsdale).
  - Holes down, players across, pages stacked top and bottom with a horizontal fold, plus hole names, yardages by tee, par and handicap (the Wade Hampton style card).
- **Scoring notation:** a circle for under par, a single square for bogey, a double square for double bogey or worse. Handwritten initials sit above the player column.
- **Summary rows:** Out, In, Total, Rating, Slope, Hcp, Net, then Date, Scorer and Attest.

Plan changes:

- **Interior orientation follows measured space, not fold posture. (Confirmed by you.)** Wide available area: holes across with pages side by side. Tall available area: holes down with pages stacked. Decide with `onGeometryChange`, never from hinge state. This keeps your "do not design for poses" rule.
- **Score notation** replaces the colored cell fills in booklet pages: circle, square, double square, and a double circle for eagle. The existing albatross mark stays for a 2 on a par 5.
- **Cover templates** are parameterized by stock color, ink color, logo placement, optional subtitle lines and border style (none, thin rule, double rounded, corner dots). Colors are sampled from the logo.
- **Data gap:** `Round` stores no location, year, designer or hole names. Subtitle lines and hole names are optional and appear only when the course data has them. Check what `CourseStore` provides before promising them.
- **Shelf:** covers keep their own proportions and are staggered like the table photo, instead of a uniform grid.

## 7. Risks

- **Page host rewrite** touches the most-used screen. Keep the grid cell logic and score entry flow unchanged.
- **Size-class swap and state:** identity of the page host must be stable across the swap, or the current page and any open sheet is lost.
- **Compact grid:** nine columns per page at AX5 in landscape is the tightest case. Phase 2 verifies it before the booklet depends on it.
- **Tab sidebar plus library:** unknown interaction. Checked in 3a.
- **Schema change** (Phase 7) is outward-facing and is not applied without approval.
- **Unverified:** the real Duo point sizes, the fold position and the hinge behavior in the simulator. None of these are hardcoded.
