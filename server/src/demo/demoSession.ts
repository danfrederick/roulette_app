/**
 * Demo discovery session for testing roulette animations via the API.
 * GET /v1/demo/session — returns a rich session with 8 animation frames per lane.
 */
import type { RecommendationSession } from "../models/types.js";
import { getAllCandidates } from "../providers/mockChicagoProvider.js";
import { selectThreeLanes } from "../services/selection.js";
import type { UserProfile } from "../models/types.js";

const demoProfile: UserProfile = {
  userId: "demo_user",
  interests: ["outdoors", "food", "art", "fitness", "live_music"],
  vibes: ["social", "low_pressure"],
  budgetMin: 0,
  budgetMax: 60,
  radiusMeters: 15000,
  accessibilityNeeds: [],
  preferredDays: ["friday", "saturday", "sunday"],
};

export function createDemoSession(): RecommendationSession {
  const items = getAllCandidates();
  const ctx = {
    userLat: 41.8819,
    userLng: -87.6278,
    radiusMeters: 15000,
    timeWindow: "tonight",
    excludedItemIds: new Set<string>(),
    excludedVenueNames: new Set<string>(),
    dislikedItemIds: new Set<string>(),
    recentlyShownItemIds: new Set<string>(),
    sessionVenueNames: new Set<string>(),
  };

  const { lanes } = selectThreeLanes(items, demoProfile, ctx);
  const now = new Date();

  return {
    sessionId: "demo_session_api",
    generatedAt: now.toISOString(),
    expiresAt: new Date(now.getTime() + 15 * 60 * 1000).toISOString(),
    lanes: lanes.map((lane) => ({
      ...lane,
      // Extra spin frames so API-driven animation is easy to see
      animationCandidates: [
        ...lane.animationCandidates,
        ...lane.animationCandidates.slice(1, 4),
        lane.selectedItem,
      ],
    })),
  };
}
