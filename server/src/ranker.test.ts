import { describe, it, expect } from "vitest";
import { scoreCandidate } from "../src/services/ranker.js";
import type { DiscoveryItem, UserProfile } from "../src/models/types.js";
import { selectThreeLanes } from "../src/services/selection.js";
import { getAllCandidates } from "../src/providers/mockChicagoProvider.js";

const baseItem: DiscoveryItem = {
  id: "test:1",
  source: "test",
  sourceUrl: "https://example.com/1",
  type: "event",
  title: "Test Event",
  description: "A test event for unit testing purposes.",
  categories: ["fitness", "outdoors"],
  vibes: ["calm"],
  imageUrl: "https://example.com/img.jpg",
  startAt: "2026-06-21T18:00:00-05:00",
  endAt: "2026-06-21T19:00:00-05:00",
  timezone: "America/Chicago",
  priceMin: 0,
  priceMax: 10,
  currency: "USD",
  venueName: "Test Park",
  address: "123 Test St, Chicago, IL",
  latitude: 41.8826,
  longitude: -87.6192,
  accessibility: [],
  ageRestriction: null,
  bookingUrl: "https://example.com/1",
  lastVerifiedAt: "2026-06-20T10:00:00Z",
};

const profile: UserProfile = {
  userId: "user_test",
  interests: ["fitness", "outdoors"],
  vibes: ["calm"],
  budgetMin: 0,
  budgetMax: 50,
  radiusMeters: 10000,
  accessibilityNeeds: [],
  preferredDays: ["friday"],
};

describe("scoreCandidate", () => {
  it("scores matching interests higher", () => {
    const ctx = {
      userLat: 41.8819,
      userLng: -87.6278,
      radiusMeters: 10000,
      timeWindow: "tonight",
      excludedItemIds: new Set<string>(),
      excludedVenueNames: new Set<string>(),
      dislikedItemIds: new Set<string>(),
      recentlyShownItemIds: new Set<string>(),
      sessionVenueNames: new Set<string>(),
    };

    const result = scoreCandidate(baseItem, profile, ctx);
    expect(result).not.toBeNull();
    expect(result!.interestMatch).toBeGreaterThan(0.5);
    expect(result!.finalScore).toBeGreaterThan(0);
  });

  it("excludes items outside radius", () => {
    const farItem = { ...baseItem, latitude: 42.5, longitude: -87.0 };
    const ctx = {
      userLat: 41.8819,
      userLng: -87.6278,
      radiusMeters: 1000,
      timeWindow: "tonight",
      excludedItemIds: new Set<string>(),
      excludedVenueNames: new Set<string>(),
      dislikedItemIds: new Set<string>(),
      recentlyShownItemIds: new Set<string>(),
      sessionVenueNames: new Set<string>(),
    };

    expect(scoreCandidate(farItem, profile, ctx)).toBeNull();
  });

  it("excludes disliked items", () => {
    const ctx = {
      userLat: 41.8819,
      userLng: -87.6278,
      radiusMeters: 10000,
      timeWindow: "tonight",
      excludedItemIds: new Set<string>(),
      excludedVenueNames: new Set<string>(),
      dislikedItemIds: new Set([baseItem.id]),
      recentlyShownItemIds: new Set<string>(),
      sessionVenueNames: new Set<string>(),
    };

    expect(scoreCandidate(baseItem, profile, ctx)).toBeNull();
  });

  it("applies repeat penalty for recently shown items", () => {
    const ctx = {
      userLat: 41.8819,
      userLng: -87.6278,
      radiusMeters: 10000,
      timeWindow: "tonight",
      excludedItemIds: new Set<string>(),
      excludedVenueNames: new Set<string>(),
      dislikedItemIds: new Set<string>(),
      recentlyShownItemIds: new Set([baseItem.id]),
      sessionVenueNames: new Set<string>(),
    };

    const withRepeat = scoreCandidate(baseItem, profile, ctx);
    const withoutRepeat = scoreCandidate(baseItem, profile, {
      ...ctx,
      recentlyShownItemIds: new Set<string>(),
    });

    expect(withRepeat!.finalScore).toBeLessThan(withoutRepeat!.finalScore);
  });
});

describe("selectThreeLanes", () => {
  it("returns three diverse lanes", () => {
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

    const { lanes } = selectThreeLanes(items, profile, ctx);
    expect(lanes.length).toBe(3);

    const ids = lanes.map((l) => l.selectedItem.id);
    expect(new Set(ids).size).toBe(3);

    const venues = lanes
      .map((l) => l.selectedItem.venueName?.toLowerCase())
      .filter(Boolean);
    expect(new Set(venues).size).toBe(venues.length);
  });

  it("assigns distinct lane roles", () => {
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

    const { lanes } = selectThreeLanes(items, profile, ctx);
    const roles = lanes.map((l) => l.lane);
    expect(roles).toContain("best_fit");
    expect(roles).toContain("new_discovery");
    expect(roles).toContain("easy_yes");
  });
});
