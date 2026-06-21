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

## Repository layout
- `LocalDiscovery/` — iOS SwiftUI app (iOS 17+)
- `server/` — TypeScript discovery API with deterministic ranking
- `supabase/migrations/` — Postgres schema for production deployment
- `project.yml` — XcodeGen project definition

## Launch city
MVP uses curated Chicago-area data via `server/src/providers/mockChicagoProvider.ts`.

## Running locally
1. `cd server && npm install && npm run dev`
2. Generate Xcode project: `xcodegen generate` (requires XcodeGen)
3. Open `LocalDiscovery.xcodeproj` and run on Simulator

## API surface
See `local_discovery_roulette_ios_agent_build_spec.md` section 9.
