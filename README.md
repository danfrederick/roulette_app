# Local Discovery Roulette — MVP

A privacy-conscious iOS app that helps people discover nearby events, activities, and local businesses through three animated "roulette" recommendation lanes.

**Launch city:** Chicago, IL (curated verified data)

## What's included

### iOS App (`LocalDiscovery/`)
- Sign in with Apple + guest preview
- Interest/vibe onboarding with editable preferences
- Location-on-demand discovery with manual city fallback
- Three-lane roulette animation with Skip / Reveal now / Reduce Motion support
- Card actions: save, refresh, pass, details
- Detail sheet: maps, calendar, share, provider link, report
- Saved list and profile management

### Backend (`server/`)
- TypeScript/Express API matching spec section 9
- Deterministic ranking with diversity rules across three lanes
- 12 curated Chicago-area discovery items (mock provider)
- In-memory store for MVP (swap for Supabase Postgres in production)
- Rate limiting, structured logging, public share pages
- Unit tests for scoring and lane selection

### Database (`supabase/migrations/`)
- Full Postgres schema with RLS policies for production deployment

## Quick start

### 1. Start the backend

```bash
cd server
npm install
npm run dev
```

Server runs at `http://localhost:3000`. Verify with:

```bash
curl http://localhost:3000/health
```

### 2. Generate and open the iOS project

Install [XcodeGen](https://github.com/yonaskolb/XcodeGen) if needed:

```bash
brew install xcodegen
```

```bash
xcodegen generate
open LocalDiscovery.xcodeproj
```

Select an iOS 17+ Simulator and run. The app connects to `http://127.0.0.1:3000`.

> **Simulator networking:** Uses `127.0.0.1` for localhost. Override with the `DISCOVERY_API_URL` environment variable in your Xcode scheme if needed.

### Sign in with Apple (required for Apple ID login)

Sign in with Apple **does not work out of the box** without Apple Developer setup. For local MVP testing, use **Continue as Guest** instead.

To enable Apple ID sign-in:

1. **Apple Developer Program** — You need a paid membership ($99/year).
2. **Register the App ID** at [developer.apple.com](https://developer.apple.com/account/resources/identifiers/list):
   - Bundle ID: `com.localdiscovery.app`
   - Enable **Sign in with Apple**
3. **Set your Development Team in Xcode:**
   - Open `LocalDiscovery.xcodeproj`
   - Select the **LocalDiscovery** target → **Signing & Capabilities**
   - Choose your **Team**
   - Confirm **Sign in with Apple** appears under Capabilities (add it if missing)
4. **Simulator:** Open **Settings → Apple Account** and sign in with an Apple ID (can be a sandbox/test account).
5. **Physical device:** Use a device registered to your provisioning profile.

If sign-in fails, the app now shows an alert explaining why. Common causes:
- No Development Team selected in Xcode
- App ID not registered with Sign in with Apple
- Not signed into an Apple ID on the Simulator/device

See `Config.xcconfig.example` for setting `DEVELOPMENT_TEAM` when using XcodeGen.

## Testing roulette & card animations

### Option A — In-app demo (easiest, no server)

1. Run the app in Xcode (**Debug** build)
2. Sign in as **Guest** and complete onboarding
3. On the Discover screen, tap **Preview roulette animation**
4. Use **Skip animation**, **Reveal now**, and **Replay animation** to test each mode
5. Test **Reduce Motion**: Simulator → Settings → Accessibility → Motion → Reduce Motion ON, then replay

Demo data lives in `LocalDiscovery/Resources/MockDiscoveryData.swift` (12 cards, 8 spin frames per lane).

### Option B — Xcode Previews (fastest iteration)

Open `LocalDiscovery/Components/RoulettePreviews.swift` and use Canvas previews:
- **Roulette lane — spinning**
- **All three lanes**
- **Recommendation card**

### Option C — Live server data

With the server running, tap **Find things near me** (or allow Chicago fallback). The API returns real ranked cards with animation sequences.

Extra demo endpoint with extended spin frames:
```bash
curl http://127.0.0.1:3000/v1/demo/session
```

### 3. Run tests

```bash
# Backend
cd server && npm test

# iOS — run LocalDiscoveryTests target in Xcode (Cmd+U)
```

## Architecture

```
User taps "Find things near me"
        ↓
iOS LocationService (when-in-use permission)
        ↓
POST /v1/discovery/sessions
        ↓
Retrieve candidates → score → diversify → pick 3 lanes
        ↓
Roulette animation (cosmetic, pre-loaded results)
        ↓
Card actions → feedback, maps, calendar, share
```

## API endpoints

| Method | Path | Description |
|--------|------|-------------|
| POST | `/v1/discovery/sessions` | Create discovery session |
| POST | `/v1/discovery/sessions/:id/lanes/:lane/refresh` | Refresh one lane |
| GET | `/v1/discovery/items/:id` | Item details |
| POST | `/v1/discovery/feedback` | Record user feedback |
| GET/PUT | `/v1/profile` | User preferences |
| GET | `/v1/saved` | Saved items |
| GET | `/r/:shareId` | Public share page |

Auth: `Authorization: Bearer user_<id>` (MVP dev token from Sign in with Apple or guest flow).

## Production next steps

1. Connect backend to Supabase Postgres using `supabase/migrations/`
2. Replace mock provider with licensed event/place API adapters
3. Add Supabase Auth JWT validation in server middleware
4. Deploy server separately; set `DISCOVERY_API_URL` in iOS scheme
5. Enable Sign in with Apple capability with your Apple Developer team ID in `project.yml`

## Spec reference

See [`local_discovery_roulette_ios_agent_build_spec.md`](local_discovery_roulette_ios_agent_build_spec.md) for the full product specification.

See [`AGENTS.md`](AGENTS.md) for coding agent rules.
