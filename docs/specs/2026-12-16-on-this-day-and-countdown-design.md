# "Ngày này năm xưa" + "Còn bao lâu" — Design Spec

Date: 2026-12-16 · Status: awaiting approval · Scope: Today screen + microCMS content + app icon

## 1. Intent

Today screen answers "what day is it" but not "what happened on this day" or "what is coming".
Add two content blocks to the Today screen and re-skin the app icon.

## 2. Goals
1. Show notable Vietnamese historical/cultural events that happened on today's solar date, sourced from microCMS.
2. Show countdowns to Tết, upcoming public festivals/holidays, and the next giỗ (death anniversary).
3. New app icon (light + dark variants) rendered into the existing asset catalog.

## 3. Non-goals
- No new tab, no new navigation destination beyond one detail sheet each.
- No user-configurable countdown targets (that would be a separate `CountdownTarget` entity + UI; add later).
- No lunar-keyed historical events in v1 (solar `day`/`month` key only).
- No changes to lunar engine, StoreKit, gates, or reminder scheduling.
- Events are free content; no Pro gate.

## 4. Approaches considered

**On This Day**
- **A (chosen): microCMS `onevents` endpoint + bundled JSON fallback + UserDefaults cache**, mirroring `HybridProverbRepository`. Offline-first: bundled seed on first launch, background sync refreshes it. Editors add events without an app release.
- B: bundled-only JSON. Simplest, but every content fix ships a build — rejected by owner's choice to store in microCMS.
- C: fetch per-day from public APIs (Wikipedia) at runtime. Needs network per screen, no Vietnamese curation, unreliable — rejected.

**Countdown**
- **A (chosen): compute at render from existing sources** — lunar 1/1 for Tết, `bundled_holidays.json` for festivals, `ReminderEvent` (`.deathAnniversary`, `.ancestral`) for giỗ. Sort by days remaining, show top 3. No persistence, no migration, no new UI for input.
- B: `CountdownTarget` entities letting the user pick arbitrary dates. More powerful, needs form, SwiftData migration, Pro gate — deferred to a later request.
- C: Tết + holidays only, keep the current `memorialRow` for giỗ. Rejected: two adjacent countdown blocks read as duplicates.

## 5. Data model

### 5.1 Domain (new, `VNCalendarDomain`)
```swift
public struct OnEvent: Sendable, Hashable, Identifiable {
    public let id: String        // microCMS contentId
    public let day: Int          // 1...31
    public let month: Int        // 1...12
    public let year: Int         // event year
    public let title: String
    public let body: String
    public let category: OnEventCategory   // .history, .culture, .festival
}

public protocol OnEventRepositoryProtocol: Sendable {
    func fetchOnEvents() async throws -> [OnEvent]
    func synchronizeRemoteContent() async throws
}
```

### 5.2 microCMS API
- Endpoint: `onevents`, list type.
- Fields: `day` (number, required), `month` (number, required), `year` (number, required), `title` (text, required), `body` (textArea, required), `category` (select: `lich-su` | `van-hoa` | `le-tet`).
- ~1–2 entries per day. Total will exceed the list API's 100-item page, so:
  `MicroCMSClient.fetchList` gains an `offset` parameter and `HybridOnEventRepository` pages until a short page is returned. Existing callers unaffected (default `offset: 0`).
- Cache: `UserDefaults` key `onevents_cache_json`, ETag key `microcms_etag_onevents` (reuse the client's convention).
- Bundled fallback: `Packages/VNCalendarData/Sources/VNCalendarData/Resources/bundled_onevents.json` — a seed subset (~40 days) so the card is never empty on a fresh offline install.

### 5.3 Countdown domain (computed, not persisted)
```swift
public struct UpcomingMilestone: Equatable, Identifiable {
    public enum Kind { case tet, holiday, memorial }
    public let kind: Kind
    public let title: String
    public let subtitle: String?   // lunar label, e.g. "Mùng 1 tháng Giêng"
    public let daysUntil: Int
}
```
Built in `CalendarMainViewModel` (`apply(_:)` + `loadData`), sorted ascending, `prefix(3)`.

## 6. UI

### 6.1 Today screen order (after change)
1. `TodaySkyBanner`
2. `blocCard`
3. `TodayCardActions`
4. **`TodayCountdownCard`** (replaces `memorialRow`)
5. **`TodayOnThisDayCard`** (hidden when no events)
6. `hoursSection`, `adviceSection`

### 6.2 `TodayCountdownCard` (new, `App/Features/Today/`)
```
┌──────────────────────────────────┐
│ CÒN BAO LÂU                       │
│ 🎋 Tết Bính Ngọ        47 ngày    │
│     Mùng 1 tháng Giêng            │
│ 🏮 Giỗ ông nội          12 ngày   │
│     Mùng 9 tháng Mười             │
└──────────────────────────────────┘
```
- Uses `VNGroupHeader` + `VNGroupCard` + `VNListRow` (existing design-system pieces).
- Day count formatting localised (`countdown.days`), "Hôm nay" when 0.

### 6.3 `TodayOnThisDayCard`
```
┌──────────────────────────────────┐
│ NGÀY NÀY NĂM XƯA                  │
│ 1946  Toàn quốc kháng chiến   →   │
│ 1993  Huế được công nhận …    →   │
└──────────────────────────────────┘
```
- Max 2 rows for today's date, most recent year first... ordered by year ascending (oldest first) — reviewer's call, default ascending.
- Tap row → `AppSheet.onEventDetail(OnEvent)` sheet: year, title, full body, category chip. Routed through `AppRouter` like other sheets.
- Card hidden entirely when zero events (no empty state).

## 7. Icon re-skin
- Concept generated in OpenDesign (heritage palette, cinnabar + gold + paper), 1024×1024.
- `scripts/render_app_icon.py` renders the final PNGs; light variant + dark variant (`AppIcon-1024-dark.png` already referenced in `Contents.json`).
- Scope: asset catalog only. No in-app artwork changes.

## 8. Constraints
- Swift 6 strict concurrency; repositories stay `Sendable`, cache access `nonisolated(unsafe) UserDefaults` as in existing repos.
- All user-facing strings go through `Localizable.xcstrings` (vi + en).
- Preview/simulator verification only; no CloudKit or push changes.

## 9. Verification
- Unit tests: `OnEvent` day/month lookup (including 29/2 no-crash), repository decode of bundled JSON, countdown sort + "today" case, Tết next-occurrence across a year boundary.
- `xcodebuild` build for the `AnNien` scheme + tests pass in simulator.
- Manual: Today screen renders both cards; tap event opens detail sheet; card hidden on a day with no events.

## 10. Left to the builder
- Exact seed content of `bundled_onevents.json` (subset chosen for first-launch value).
- Row styling details (icon per category) within design-system tokens.
- Whether the countdown card shows 2 or 3 milestones — implement at 3, adjust from screenshot review.
