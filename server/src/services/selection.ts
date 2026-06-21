import type {
  DiscoveryItem,
  DisplayCard,
  GroundedExplanation,
  LaneResult,
  LaneRole,
  UserProfile,
} from "../models/types.js";
import {
  haversineDistanceMeters,
  scoreCandidate,
  type RankingContext,
} from "./ranker.js";

interface ScoredItem {
  item: DiscoveryItem;
  score: number;
}

function priceLabel(item: DiscoveryItem): string {
  const max = item.priceMax ?? item.priceMin;
  const min = item.priceMin ?? item.priceMax;
  if (max === 0 || (min === 0 && max === 0)) return "Free";
  if (max !== null && max !== undefined && max <= 15) return "$";
  if (max !== null && max !== undefined && max <= 40) return "$$";
  if (min !== null && min !== undefined) return `$${min}${max && max !== min ? `–$${max}` : ""}`;
  return "See listing";
}

function timingSummary(item: DiscoveryItem, distanceMeters: number): string {
  const miles = (distanceMeters / 1609.34).toFixed(1);
  if (item.startAt) {
    const start = new Date(item.startAt);
    const formatter = new Intl.DateTimeFormat("en-US", {
      weekday: "short",
      hour: "numeric",
      minute: "2-digit",
    });
    return `${formatter.format(start)} · ${miles} mi`;
  }
  return `${miles} mi away`;
}

function typeBadge(item: DiscoveryItem): string {
  const map: Record<string, string> = {
    event: "Event",
    place: "Place",
    class: "Class",
    volunteer: "Volunteer",
    outdoor: "Outdoor",
  };
  return map[item.type] ?? "Activity";
}

function generateExplanation(
  item: DiscoveryItem,
  profile: UserProfile,
  distanceMeters: number
): GroundedExplanation {
  const reasons: string[] = [];
  const matchedInterests = item.categories.filter((c) =>
    profile.interests.includes(c)
  );
  if (matchedInterests.length > 0) {
    reasons.push(
      `Matches your interest in ${matchedInterests.slice(0, 2).join(" and ").replace(/_/g, " ")}.`
    );
  }
  const miles = (distanceMeters / 1609.34).toFixed(1);
  reasons.push(`About ${miles} miles away.`);
  const label = priceLabel(item);
  if (label === "Free") {
    reasons.push("Listed cost is free.");
  } else if (item.priceMax !== null && item.priceMax <= profile.budgetMax) {
    reasons.push(`Fits your budget at ${label}.`);
  }

  return {
    headline: reasons[0] ?? "A nearby option worth exploring",
    reasons: reasons.slice(0, 3),
    confidence: matchedInterests.length > 0 ? "high" : "medium",
  };
}

function toDisplayCard(
  item: DiscoveryItem,
  profile: UserProfile,
  userLat: number,
  userLng: number
): DisplayCard {
  const distanceMeters = haversineDistanceMeters(
    userLat,
    userLng,
    item.latitude,
    item.longitude
  );
  return {
    ...item,
    distanceMeters,
    priceLabel: priceLabel(item),
    timingSummary: timingSummary(item, distanceMeters),
    typeBadge: typeBadge(item),
    explanation: generateExplanation(item, profile, distanceMeters),
  };
}

function pickForLane(
  role: LaneRole,
  scored: ScoredItem[],
  usedIds: Set<string>,
  usedCategories: Set<string>,
  usedVenues: Set<string>
): ScoredItem | null {
  const available = scored.filter(
    (s) =>
      !usedIds.has(s.item.id) &&
      !(s.item.venueName && usedVenues.has(s.item.venueName.toLowerCase()))
  );

  if (available.length === 0) return null;

  const sorters: Record<LaneRole, (a: ScoredItem, b: ScoredItem) => number> = {
    best_fit: (a, b) => b.score - a.score,
    new_discovery: (a, b) => {
      const aNovel = a.item.categories.every((c) => !usedCategories.has(c)) ? 1 : 0;
      const bNovel = b.item.categories.every((c) => !usedCategories.has(c)) ? 1 : 0;
      if (bNovel !== aNovel) return bNovel - aNovel;
      return b.score - a.score;
    },
    easy_yes: (a, b) => {
      const aEasy =
        (a.item.priceMax ?? 0) <= 20 && a.item.type !== "event" ? 1 : 0;
      const bEasy =
        (b.item.priceMax ?? 0) <= 20 && b.item.type !== "event" ? 1 : 0;
      if (bEasy !== aEasy) return bEasy - aEasy;
      return b.score - a.score;
    },
  };

  const sorted = [...available].sort(sorters[role]);

  for (const candidate of sorted) {
    const cats = candidate.item.categories;
    const hasNewCategory = cats.some((c) => !usedCategories.has(c));
    if (role === "best_fit" || hasNewCategory || usedCategories.size === 0) {
      return candidate;
    }
  }

  return sorted[0] ?? null;
}

export function selectThreeLanes(
  items: DiscoveryItem[],
  profile: UserProfile,
  ctx: RankingContext
): { lanes: LaneResult[]; remainingIds: string[] } {
  const scored: ScoredItem[] = [];

  for (const item of items) {
    const breakdown = scoreCandidate(item, profile, ctx);
    if (breakdown && breakdown.finalScore > 0) {
      scored.push({ item, score: breakdown.finalScore });
    }
  }

  scored.sort((a, b) => b.score - a.score);

  const roles: LaneRole[] = ["best_fit", "new_discovery", "easy_yes"];
  const usedIds = new Set<string>();
  const usedCategories = new Set<string>();
  const usedVenues = new Set<string>();
  const lanes: LaneResult[] = [];

  for (const role of roles) {
    const pick = pickForLane(role, scored, usedIds, usedCategories, usedVenues);
    if (!pick) continue;

    usedIds.add(pick.item.id);
    pick.item.categories.forEach((c) => usedCategories.add(c));
    if (pick.item.venueName) usedVenues.add(pick.item.venueName.toLowerCase());
    ctx.sessionVenueNames.add(pick.item.venueName?.toLowerCase() ?? "");

    const display = toDisplayCard(pick.item, profile, ctx.userLat, ctx.userLng);
    const animationPool = scored
      .filter((s) => s.item.id !== pick.item.id)
      .slice(0, 8)
      .map((s) => toDisplayCard(s.item, profile, ctx.userLat, ctx.userLng));

    const replacements = scored
      .filter((s) => !usedIds.has(s.item.id))
      .slice(0, 5)
      .map((s) => s.item.id);

    lanes.push({
      lane: role,
      selectedItem: display,
      animationCandidates: [display, ...animationPool.slice(0, 7)],
      replacementItemIds: replacements,
    });
  }

  const remainingIds = scored
    .filter((s) => !usedIds.has(s.item.id))
    .map((s) => s.item.id);

  return { lanes, remainingIds };
}

export function refreshLane(
  items: DiscoveryItem[],
  profile: UserProfile,
  ctx: RankingContext,
  laneRole: LaneRole,
  currentItemId: string
): LaneResult | null {
  ctx.excludedItemIds.add(currentItemId);
  const { lanes } = selectThreeLanes(items, profile, ctx);
  return lanes.find((l) => l.lane === laneRole) ?? lanes[0] ?? null;
}
