# Local Discovery Roulette — iOS App & AI-Agent Build Specification

**Document purpose:** A build-ready product, architecture, and implementation guide for an iOS app that encourages people to discover nearby events, activities, and local businesses through three animated “roulette” recommendation lanes.

**Recommended MVP stack:**

- **Client:** SwiftUI, iOS 17+
- **Authentication and database:** Supabase Auth + Postgres (or an equivalent managed backend)
- **Server layer:** TypeScript/Node or Python/FastAPI service, deployed separately from the iOS client
- **Maps and directions:** MapKit / Apple Maps
- **Calendar:** EventKit / EventKitUI
- **Sharing:** SwiftUI `ShareLink` or `UIActivityViewController`
- **AI:** A server-side model call through a controlled tools interface
- **Observability:** structured server logs, analytics events, crash reporting

> **Do not ship an API key inside the iOS app.** All AI calls, provider API calls, ranking, secret storage, and rate limiting belong on the server.

---

## 1. Product definition

### Working promise

> Help people become more active in their community by giving them three fresh, worthwhile nearby options that fit their interests, location, time, and mood.

### Primary user

A person who wants something to do locally but does not want to spend twenty minutes searching event sites, maps, and social media.

### Core user flow

1. **Launch / account**
   - Show a concise value proposition.
   - Sign in with Apple is the primary iOS login path.
   - Offer guest preview only if it fits the product and privacy model; require an account before saving preferences or history.

2. **Onboarding / preference board**
   - Let users choose interests, activity types, vibes, budget, distance tolerance, accessibility needs, and preferred days/times.
   - Examples: live music, art, fitness, outdoors, coffee, museums, volunteering, food, classes, nightlife, family-friendly, calm, social, low-cost, spontaneous.
   - Make all choices editable later in Profile.

3. **Main discovery screen**
   - Request location only when the user taps a clear action such as **Find things near me**.
   - Retrieve and rank a candidate pool in the background.
   - Present three independently animated horizontal roulette lanes.
   - Each lane settles on one rich recommendation card.

4. **Card actions**
   - **Like / save** — strengthen future recommendations and add to a saved list.
   - **Refresh** — replace one card or re-roll all three using exclusions to avoid repeats.
   - **Details** — flip or open a detail sheet.

5. **Recommendation detail**
   - Show title, hero image, category, short explanation, time/date, price range, address, distance, accessibility notes, provider attribution, and link.
   - Open directions in Apple Maps.
   - Add the activity to Calendar.
   - Share a deep link to the activity.

---

## 2. Product principles

1. **Useful before clever.** The animation should make discovery fun, but the recommendations must be trustworthy and actionable.
2. **Verified data wins.** Titles, dates, prices, locations, photos, links, and availability must come from approved data providers or business sources—not model invention.
3. **AI assists; deterministic rules decide.** Use an AI model to normalize ambiguous tags, explain recommendations, and handle natural-language preferences. Use a transparent ranking service for final selection.
4. **Never force the roulette.** Users must be able to skip animation, use Reduce Motion, or immediately see the results.
5. **Ask only for permissions required at the moment of value.** Use location while the app is in use. Ask for calendar access only after the user chooses to add an event.
6. **Diversity matters.** Three cards should not all be nearly identical coffee shops, expensive concerts, or venues across town.
7. **Every card needs an escape hatch.** Include a reliable provider link, Map action, and refresh action when information is stale or irrelevant.

---

## 3. MVP scope and deliberate non-goals

### Build in MVP

- Authentication and user profile
- Interest / vibe onboarding
- Current-location and manually selected-location support
- Curated local event and business discovery from approved sources
- Three recommendation lanes and accessible animation
- Like, dislike/not interested, save, refresh, and details
- Apple Maps directions
- Calendar creation / calendar edit flow
- Sharing
- Ranking feedback loop and basic analytics
- Backend moderation, validation, rate limits, and error handling

### Do not build in version 1

- Automatic booking, ticket purchasing, reservations, or payments
- Background location tracking
- Social graph, chat, comments, or public profiles
- Fully autonomous web browsing or scraping by an AI agent
- A complex multi-agent architecture
- Predictive “you are free now” scheduling that requires reading a user’s calendar

These are expensive, risky, or permission-heavy features. Earn the right to add them after users repeatedly save and attend recommendations.

---

## 4. Recommendation pipeline

The system should produce recommendations in this order:

```text
User preferences + location + selected time window
        ↓
Retrieve 30–100 verified candidate items from providers
        ↓
Normalize fields into one internal item format
        ↓
Reject expired, far-away, duplicate, unsafe, closed, inaccessible, or incomplete items
        ↓
Score candidates using deterministic rules
        ↓
Diversify the top candidates across category, cost, venue, distance, and activity style
        ↓
Select 3 final cards + 10–20 replacement candidates
        ↓
Optional AI-generated “Why this fits you” copy, strictly grounded in item data
        ↓
Send card payload to iOS and run roulette animation
```

### Candidate sources

Use provider adapters rather than hard-coding your app around one vendor. Potential source categories:

- Event listing provider
- Ticketing provider
- Local venue / museum / park / library feeds
- Place / business search provider
- Municipal or nonprofit community calendars
- Editorial or curated local sources, where licensing permits

**Do not scrape websites as the normal product data path.** Provider terms, image rights, availability, rate limits, and stale listings become a major operational problem. Build source adapters behind a common interface so a source can be added, paused, or replaced without redesigning the app.

### Internal `DiscoveryItem` contract

Every provider adapter should return this normalized shape before the ranking service sees it:

```json
{
  "id": "source:event:12345",
  "source": "provider_name",
  "sourceUrl": "https://provider.example/item/12345",
  "type": "event",
  "title": "Sunset Yoga in the Park",
  "description": "Outdoor yoga class for all experience levels.",
  "categories": ["fitness", "outdoors", "wellness"],
  "vibes": ["calm", "social", "low-pressure"],
  "imageUrl": "https://cdn.example/image.jpg",
  "startAt": "2026-07-11T18:00:00-05:00",
  "endAt": "2026-07-11T19:00:00-05:00",
  "timezone": "America/Chicago",
  "priceMin": 0,
  "priceMax": 20,
  "currency": "USD",
  "venueName": "Grant Park",
  "address": "337 E Randolph St, Chicago, IL",
  "latitude": 41.8826,
  "longitude": -87.6192,
  "accessibility": ["wheelchair-accessible-entrance"],
  "ageRestriction": null,
  "bookingUrl": "https://provider.example/item/12345",
  "lastVerifiedAt": "2026-06-20T10:00:00Z"
}
```

### Deterministic scoring model

Use an explainable score. Start simple and log the components.

```text
finalScore =
  0.28 × interestMatch
+ 0.18 × proximityScore
+ 0.16 × timeFit
+ 0.12 × budgetFit
+ 0.10 × freshnessScore
+ 0.08 × qualityScore
+ 0.05 × noveltyScore
+ 0.03 × communityValueScore
- repeatPenalty
- exclusionPenalty
- staleDataPenalty
```

Recommended guardrails:

- Exclude anything the user explicitly disliked.
- Exclude a previously shown item for a configurable cooldown, such as 14–30 days.
- Avoid showing the same venue in more than one lane in the same spin.
- Require category diversity when the candidate pool makes it possible.
- Respect hard user constraints first: distance, date/time, age eligibility, budget, accessibility, and selected interests.
- Never label a business or event as “open,” “available,” “free,” or “sold out” unless the provider data supports it.

### Selection policy for three lanes

Each lane should have a distinct purpose:

| Lane | Suggested role | Example |
|---|---|---|
| 1 | Best fit | An event closely aligned to chosen interests |
| 2 | New discovery | A locally relevant option outside the user’s usual pattern |
| 3 | Easy yes | Lower-friction, nearby, low-cost, or available soon |

This makes the results feel intentional instead of like three random rankings.

---

## 5. AI-agent responsibilities and boundaries

### The right role for AI

Use AI to:

- Map free-text onboarding input into approved interest and vibe tags
- Convert provider descriptions into concise, user-friendly summaries
- Generate a grounded “Why you may like this” explanation
- Classify candidates into categories and vibe labels when provider metadata is sparse
- Detect obvious duplicates that have different provider IDs
- Suggest a fallback broadened search only after deterministic retrieval returns too few results
- Help customer support or internal operations understand failure logs

### Do not let the AI agent

- Invent an event, business, venue, image, price, date, address, or link
- Call arbitrary URLs or browse uncontrolled web pages in production
- Send a calendar event, message, email, or share action without a user-initiated tap
- Modify user interests, saved items, or feedback history without an explicit user action
- Select final recommendations from raw provider data without the ranking rules
- See secrets, provider API keys, authentication tokens, or raw personal data it does not need

### Recommended tool interface

Give the agent narrow, server-controlled tools. Each tool validates arguments and returns structured data.

```text
get_user_discovery_profile(userId)
get_location_context(roundedLatitude, roundedLongitude, radiusMeters)
search_event_candidates(filters)
search_place_candidates(filters)
get_provider_item_details(itemId)
get_travel_estimate(origin, destination, mode)
normalize_candidate(candidate)
rank_candidates(candidates, profile, context)
create_grounded_explanation(item, profile)
record_recommendation_feedback(userId, itemId, action)
```

#### Tool design rules

- Validate schema before every tool call.
- Use allow-listed providers only.
- Cap result counts, geographic radius, retries, and token usage.
- Return machine-readable fields, not unstructured HTML.
- Log tool name, sanitized arguments, latency, result count, and errors.
- Make write tools idempotent with a request ID.
- Require backend authorization before any user-specific read or write operation.

### Grounded explanation contract

The model should receive only the selected item’s verified fields plus relevant preference tags. Its response must return a short controlled object:

```json
{
  "headline": "A low-key outdoor option for tonight",
  "reasons": [
    "Matches your interest in fitness and outdoor activities.",
    "It is about 1.2 miles away.",
    "The listed cost is free."
  ],
  "confidence": "high"
}
```

Reject the output and use a deterministic template if it includes facts not present in the source object.

---

## 6. iOS app architecture

### Recommended pattern

Use SwiftUI with feature-first organization and MVVM or a lightweight unidirectional data flow. Keep UI, state, services, and models separate.

```text
LocalDiscovery/
├── App/
│   ├── LocalDiscoveryApp.swift
│   ├── AppRouter.swift
│   └── AppDependencies.swift
├── Features/
│   ├── Auth/
│   ├── Onboarding/
│   ├── Discovery/
│   ├── RecommendationDetail/
│   ├── Saved/
│   └── Profile/
├── Components/
│   ├── RouletteLaneView.swift
│   ├── RecommendationCard.swift
│   ├── CardFlipView.swift
│   └── EmptyStateView.swift
├── Services/
│   ├── AuthService.swift
│   ├── LocationService.swift
│   ├── DiscoveryAPIClient.swift
│   ├── CalendarService.swift
│   ├── MapsService.swift
│   ├── ShareService.swift
│   └── AnalyticsService.swift
├── Models/
│   ├── UserProfile.swift
│   ├── DiscoveryItem.swift
│   ├── RecommendationSession.swift
│   └── FeedbackAction.swift
├── DesignSystem/
├── Resources/
└── Tests/
```

### Core iOS services and functions

| Service | Required responsibilities |
|---|---|
| `AuthService` | Sign in with Apple, session restore, sign out, account deletion request |
| `LocationService` | Request when-in-use authorization, current coordinate, manual location fallback, permission-state UI |
| `DiscoveryAPIClient` | Create discovery session, fetch results, refresh lane, fetch details, submit feedback |
| `RouletteViewModel` | Manage loading, animation state, selected cards, reroll state, failure state, accessibility fallback |
| `CalendarService` | Build event payload, present EventKit/UI flow, handle denied permission, offer `.ics` fallback |
| `MapsService` | Open Apple Maps using a verified coordinate/address and destination name |
| `ShareService` | Share title, verified deep link, image preview where permitted |
| `ImageLoader` | Remote image cache, placeholder, failed-image fallback, accessibility label |
| `AnalyticsService` | Track anonymous product events, consent-aware analytics, no raw precise location logging |

### Important UI state types

```swift
enum DiscoveryState {
    case idle
    case requestingLocation
    case loadingCandidates
    case animating
    case showingResults(RecommendationSession)
    case empty(DiscoveryEmptyReason)
    case error(DiscoveryError)
}

enum RouletteMotionPreference {
    case standard
    case reduced
    case disabled
}

enum FeedbackAction: String {
    case liked
    case saved
    case notInterested
    case refreshed
    case openedDetails
    case openedMaps
    case addedToCalendar
    case shared
}
```

---

## 7. Main-screen and roulette behavior

### Animation requirements

- Load all three final result cards **before** starting the roulette animation.
- The animation is cosmetic; it must not determine or delay the actual recommendation result.
- Each lane displays a short sequence of candidate thumbnails and then stops on its already-selected card.
- Stagger the lanes slightly so they do not all stop at the same instant.
- Respect `UIAccessibility.isReduceMotionEnabled`:
  - Show a short fade/slide reveal instead of spinning.
  - Provide a visible **Reveal now** control.
- Allow the user to tap **Skip animation** at any time.
- Do not use autoplaying flashing effects or rapid motion that may create accessibility or motion-sickness problems.

### Card requirements

Each final card should show:

- Hero image with source-approved attribution if required
- Title
- Type badge: Event, Class, Place, Volunteer, Outdoor, etc.
- One-line timing or distance summary
- Price label: Free, $, $$, or explicit listed price
- A short grounded fit reason
- Like, refresh, and details actions

### Detail screen requirements

- Full description and provider attribution
- Exact start/end time and time zone for events
- Address, map preview, and directions action
- Age restrictions and accessibility details when provided
- Save / unlike / not interested controls
- Add to Calendar
- Share
- Original provider link
- “Report incorrect info” action

---

## 8. Maps, location, calendar, and sharing

### Location

Request **when-in-use** location only after the user asks to discover nearby options. Apple’s location APIs require an authorization check before starting location services, and `requestWhenInUseAuthorization()` is the appropriate baseline for foreground discovery. Provide city, ZIP code, or neighborhood search as a full fallback for people who decline location access.

**Store less location than you can.** For personalization and analytics, store a rounded coordinate, geohash, neighborhood, or city when that meets the product need. Avoid retaining a precise continuous location history.

### Maps

Use Apple Maps via MapKit or a unified Maps URL. The directions action should open a verified venue coordinate or address in Maps rather than constructing links from model text. Keep an in-app map preview optional; the core action should still work when the user chooses to open Apple Maps.

### Calendar

Prefer the least invasive implementation:

1. Present an event-edit flow so the user can review the title, date, location, alert, and calendar before saving.
2. If direct creation is necessary, request **write-only** Calendar access rather than full calendar access.
3. Fall back to an `.ics` file or provider calendar URL if access is denied.

Never read someone’s existing calendar in version 1 just to recommend an event. That is a major privacy cost and not needed for the stated product experience.

### Sharing

Share a universal/deep link that opens an app detail page when installed and a public web page otherwise. Shared content must include only the recommendation data and never reveal a user’s private preferences or precise location.

---

## 9. Backend API surface

All calls require authentication except any explicitly designed public shared-detail endpoint.

### Create a discovery session

```text
POST /v1/discovery/sessions
```

Request:

```json
{
  "location": {
    "latitude": 41.8819,
    "longitude": -87.6278,
    "precision": "approximate"
  },
  "timeWindow": "tonight",
  "radiusMeters": 8000,
  "refreshMode": "all"
}
```

Response:

```json
{
  "sessionId": "rec_session_abc123",
  "generatedAt": "2026-06-20T19:00:00Z",
  "expiresAt": "2026-06-20T19:15:00Z",
  "lanes": [
    {
      "lane": "best_fit",
      "selectedItem": { "...": "DiscoveryItem" },
      "animationCandidates": [{ "...": "Display-safe card subset" }],
      "replacementItemIds": ["item_4", "item_5"]
    }
  ]
}
```

### Refresh one lane

```text
POST /v1/discovery/sessions/{sessionId}/lanes/{laneId}/refresh
```

The server must exclude the current card, recent session items, hard dislikes, and recently shown items unless the candidate pool is too small.

### Fetch a detail record

```text
GET /v1/discovery/items/{itemId}
```

Fetch fresh provider details where reasonable. Return an explicit `lastVerifiedAt` and `isPossiblyStale` signal when data may have changed.

### Record feedback

```text
POST /v1/discovery/feedback
```

```json
{
  "sessionId": "rec_session_abc123",
  "itemId": "source:event:12345",
  "action": "saved",
  "sourceSurface": "main_card"
}
```

### Shared details

```text
GET /r/{publicShareId}
```

This page should show only public recommendation information, source attribution, and a link to open the app. Do not expose user profile or personalized reason text that could reveal sensitive inferences.

---

## 10. Suggested data model

### Core tables

| Table | Purpose |
|---|---|
| `users` | Auth-backed account metadata |
| `user_profiles` | Preferred radius, budget range, home region, availability defaults, accessibility preferences |
| `interest_tags` | Canonical controlled vocabulary |
| `user_interest_tags` | User-selected tags and optional weights |
| `provider_items` | Normalized cached source records |
| `recommendation_sessions` | One generation batch with time, location region, algorithm version |
| `recommendation_impressions` | Each item shown to a user and lane position |
| `item_feedback` | Like, save, hide, refresh, share, calendar, map actions |
| `saved_items` | User’s saved options |
| `provider_sync_logs` | Source health, error counts, fetched-at times |
| `content_reports` | User report queue for incorrect or unsafe listings |

### Important fields

- Use opaque IDs, not raw provider URLs, as primary references.
- Store `algorithm_version` on each generated session for debugging and A/B testing.
- Store `last_verified_at` and provider expiration time for every item.
- Store dismissed/not-interested feedback separately from a simple lack of interaction.
- Use row-level security so users can read/write only their own preferences, sessions, saves, and feedback.

---

## 11. Privacy, safety, and data-quality rules

### Privacy rules

- Explain why location is requested in a pre-permission screen.
- Support approximate location and manual location entry.
- Never sell precise location data or expose it in shared links.
- Do not include raw location, authentication tokens, or personal profile fields in model prompts unless strictly necessary.
- Provide delete-account and delete-data flows.
- Define retention windows for recommendation logs and analytics.
- Use consent-aware analytics, especially for location-related events.

### Content and business-quality rules

- Attribute provider data and images according to provider requirements.
- Maintain a kill switch for every external provider.
- Filter out expired events at request time and on scheduled cleanup.
- Require a minimum quality threshold: title, location, source URL, category, and usable time or business-hours context.
- Flag unclear or conflicting data instead of presenting it as fact.
- Build a report-inaccuracy action from day one.
- Verify that age-restricted, alcohol-focused, or adult-oriented listings can be filtered according to user settings and local requirements.

### AI safety rules

- Use structured outputs with server-side schema validation.
- Use an allow-list of tool names and input fields.
- Put quotas on model calls per user/session/day.
- Do not give the model database write authority except through narrowly scoped feedback tools.
- Reject model output that contains unsupported factual claims.
- Audit prompts and tool calls with personally identifying data redacted.

---

## 12. Error, empty-state, and fallback behavior

| Situation | Correct behavior |
|---|---|
| Location denied | Ask for city, neighborhood, ZIP code, or map pin; do not block the app |
| No results nearby | Offer a larger radius, another date, or a broader activity category |
| Provider outage | Hide that source, use healthy sources, and show a friendly partial-results message only if needed |
| No image | Use a strong category placeholder, never a broken image view |
| Event expired after card shown | Mark it unavailable, remove calendar action, and offer a replacement |
| Calendar access denied | Present an `.ics` export or the provider’s calendar link |
| Maps unavailable | Copy the verified address and open the provider link |
| Network loss | Show the last successful session with an “information may be outdated” state; do not fake freshness |
| AI call fails | Use deterministic tags and template reasoning; recommendations should still work |

---

## 13. Accessibility and inclusive design

The roulette concept can be visually engaging without excluding people.

- Support Dynamic Type and avoid text baked into images.
- Give each card an accessible label with title, category, distance, time, and selected state.
- Ensure every action is reachable with VoiceOver.
- Honor Reduce Motion and provide immediate reveal.
- Maintain adequate contrast; do not use color alone to distinguish liked, saved, or unavailable states.
- Make minimum interactive targets large enough for touch use.
- Show accessibility details from source data rather than making assumptions.
- Test keyboard navigation on iPad and switch-control behavior.

---

## 14. Analytics and success metrics

### Product events

```text
onboarding_started
onboarding_completed
location_permission_prompted
location_permission_granted
location_manual_entry_used
discovery_session_requested
discovery_session_completed
roulette_skipped
roulette_revealed
card_viewed
card_details_opened
card_liked
card_not_interested
card_refreshed
card_saved
maps_opened
calendar_started
calendar_saved
share_started
provider_link_opened
recommendation_reported
```

### Metrics that matter

- Onboarding completion rate
- Location permission acceptance rate and manual-location fallback rate
- Recommendation session success rate
- Detail-open rate
- Save rate
- Maps-open and calendar-save rates
- Refresh rate per lane
- Repeat-use rate in 7 and 30 days
- Diversity and provider-coverage metrics
- Stale/expired card rate
- Recommendation complaint/report rate

Do not treat time spent watching the roulette as the success metric. Saving, visiting, adding to Calendar, and returning to discover again are more meaningful.

---

## 15. Testing strategy

### Unit tests

- Scoring calculations and tie-breaking
- Diversity rules
- Repeat cooldown behavior
- Interest-tag mapping
- Date/time-zone conversion
- Event expiration checks
- Calendar payload creation
- Maps URL / map-item construction
- Location permission states
- API request/response decoding

### Integration tests

- A mock provider returns events, businesses, duplicates, malformed records, and zero results.
- Refresh excludes the current card and recent impressions.
- Dislike feedback affects future sessions.
- A stale provider item is removed or properly labeled.
- A denied Calendar permission still provides a fallback.

### UI tests

- New account onboarding
- Location denied path
- Three-lane spin and immediate-reveal mode
- Reduce Motion mode
- Card flip/detail sheet
- Like, save, refresh, maps, calendar, and share flows
- Empty and offline states

### Evaluation dataset for the AI layer

Create a small version-controlled set of real-looking but non-production examples:

```text
- Profile: outdoors + inexpensive + 3 miles + tonight
- Profile: arts + calm + Saturday afternoon
- Profile: social + new to city + wheelchair access
- Profile: no nightlife + family-friendly + Sunday
- Case: only three low-quality candidates returned
- Case: duplicate event found from two providers
- Case: source description has conflicting date/time fields
```

For each case, define expected category exclusions, hard constraints, acceptable recommendations, and forbidden claims. Run this suite before changing prompts, model versions, provider mappings, or ranking weights.

---

## 16. AI coding-agent instructions

Place an `AGENTS.md` file at the repository root and keep it current. Your coding agent should follow these project rules:

```md
# AGENTS.md

## Product objective
Build a privacy-conscious iOS discovery app that presents three nearby recommendations based on user preferences and verified provider data.

## Non-negotiable rules
- Use SwiftUI and async/await.
- Never place API keys in iOS source code, plist files, Git, or logs.
- All third-party provider and AI calls occur through the backend.
- Do not invent recommendation data in the client.
- Keep all model output schema-validated.
- Respect Reduce Motion and provide a non-animated reveal path.
- Request location only when the user initiates discovery.
- Use the least-privileged Calendar path; do not read calendars for MVP.
- Add unit tests for new ranking logic and user-facing state transitions.
- Keep PRs small and avoid unrelated refactors.

## Definition of done for every feature
- Builds cleanly in Xcode.
- Handles loading, success, empty, permission-denied, and failure states.
- Includes accessibility labels and Dynamic Type support.
- Includes unit/UI tests where appropriate.
- Has no secrets in source code.
- Logs errors without PII.
```

### Good coding-agent task prompts

Use small, verifiable tasks rather than asking an agent to build the entire app in one shot.

```text
Create the SwiftUI onboarding feature only. Use a controlled list of interest tags, persist selected tags locally behind a repository interface, support accessibility labels and Dynamic Type, and write tests for selection and deselection. Do not add network calls.
```

```text
Build a `DiscoveryAPIClient` using async/await and protocol-based dependency injection. Implement mock responses for loading, success, empty, stale item, and network failure. Do not use real API keys or direct provider calls from iOS.
```

```text
Implement the roulette presentation layer using preloaded card data. Add standard, reduced-motion, and immediate-reveal modes. The animation must never change recommendation order or make network calls. Add UI tests for skip and reduced motion.
```

```text
Implement a deterministic `RecommendationRanker` on the backend. Add tests for hard constraints, duplicate venues, dislike exclusions, cooldowns, and diversity across three lanes. Return a score explanation for server logs, not for the client by default.
```

### Avoid these coding-agent prompts

```text
Build the entire app with AI and make it production ready.
```

```text
Search the web and scrape every local event website.
```

```text
Make the agent autonomously decide, schedule, and share anything it thinks the user will like.
```

These are vague, hard to test, and likely to introduce privacy, security, and product-quality failures.

---

## 17. Recommended build phases

### Phase 0 — Product and data decisions

- Define one launch city or region.
- Select initial approved data providers and verify licensing/attribution requirements.
- Define controlled tag vocabulary.
- Design the card schema and ranking constraints.
- Decide what qualifies as an event, activity, business, and community opportunity.

### Phase 1 — Clickable iOS prototype

- Build the launch, sign-in, onboarding, main, card, and detail views with mock data.
- Validate the roulette interaction with real people before integrating APIs.
- Add Reduce Motion and skip animation now, not later.

### Phase 2 — Core backend and real discovery

- Add authentication, user profile storage, provider adapters, normalized items, and deterministic ranking.
- Implement discovery sessions and card refresh.
- Add logging, rate limiting, caching, and health checks.

### Phase 3 — Actionability

- Add maps, calendar, share, saved items, feedback, and report-inaccuracy features.
- Add deep links and a small public share page.

### Phase 4 — Personalization and quality

- Tune scoring from actual interaction data.
- Add agent-assisted tag normalization and grounded explanations.
- Improve diversity and novelty rules.
- Add quality dashboards for stale listings, provider health, and recommendation outcomes.

### Phase 5 — Optional expansion

- Widgets / App Intents such as “Find something nearby.”
- Scheduled local discovery notifications, with explicit opt-in.
- Friends/group plans only after privacy and moderation design is ready.
- More providers and more cities.

---

## 18. Launch checklist

### Product

- [ ] Recommendations are current, relevant, diverse, and actionable.
- [ ] Users can refresh, hide, save, and report each recommendation.
- [ ] Location-denied users can still discover activities.
- [ ] Every card has source attribution and a working destination link.

### Technical

- [ ] No secret exists in the iOS app bundle or source repository.
- [ ] Provider adapters use timeouts, retries, circuit breaking, caching, and source health metrics.
- [ ] Ranking and AI outputs are logged with redaction.
- [ ] Expired or incomplete items are filtered.
- [ ] Error handling and offline behavior are tested.
- [ ] App builds and runs on a real device, not only Simulator.

### Privacy and trust

- [ ] Permission copy is clear and contextual.
- [ ] Privacy policy explains location, personalization, analytics, and deletion.
- [ ] Calendar actions require an explicit user tap.
- [ ] Shared links never disclose private preference or location information.
- [ ] Account and data deletion are supported.

### Accessibility

- [ ] VoiceOver walkthrough is complete.
- [ ] Reduce Motion experience is complete.
- [ ] Dynamic Type, contrast, touch targets, and localization-ready layouts are checked.

---

## 19. Official implementation references

Use current official documentation during implementation; APIs and platform requirements evolve.

- Apple SwiftUI: https://developer.apple.com/documentation/swiftui
- Sign in with Apple: https://developer.apple.com/documentation/signinwithapple
- Core Location authorization: https://developer.apple.com/documentation/corelocation/requesting-authorization-to-use-location-services
- MapKit and Apple Maps: https://developer.apple.com/documentation/mapkit/
- Unified Apple Maps URLs: https://developer.apple.com/documentation/mapkit/unified-map-urls
- EventKit and EventKitUI: https://developer.apple.com/documentation/eventkit/accessing-calendar-using-eventkit-and-eventkitui
- App Intents: https://developer.apple.com/documentation/appintents
- OpenAI API platform: https://platform.openai.com/

---

## Bottom line

Build this as a reliable local-discovery product with a playful roulette reveal—not as an autonomous AI that scrapes the internet and improvises facts. The best early version is one city, a small set of reliable data sources, explicit user preferences, deterministic ranking, three genuinely varied cards, and clear actions that help the user actually go do something.
