import type { DiscoveryItem, UserProfile, ScoreBreakdown } from "./types.js";

const WEIGHTS = {
  interestMatch: 0.28,
  proximityScore: 0.18,
  timeFit: 0.16,
  budgetFit: 0.12,
  freshnessScore: 0.1,
  qualityScore: 0.08,
  noveltyScore: 0.05,
  communityValueScore: 0.03,
};

export interface RankingContext {
  userLat: number;
  userLng: number;
  radiusMeters: number;
  timeWindow: string;
  excludedItemIds: Set<string>;
  excludedVenueNames: Set<string>;
  dislikedItemIds: Set<string>;
  recentlyShownItemIds: Set<string>;
  sessionVenueNames: Set<string>;
}

function haversineMeters(
  lat1: number,
  lng1: number,
  lat2: number,
  lng2: number
): number {
  const R = 6371000;
  const toRad = (d: number) => (d * Math.PI) / 180;
  const dLat = toRad(lat2 - lat1);
  const dLng = toRad(lng2 - lng1);
  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLng / 2) ** 2;
  return R * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}

function interestMatch(item: DiscoveryItem, profile: UserProfile): number {
  if (profile.interests.length === 0) return 0.5;
  const matches = item.categories.filter((c) =>
    profile.interests.includes(c)
  ).length;
  const vibeMatches = item.vibes.filter((v) => profile.vibes.includes(v)).length;
  const total = profile.interests.length + profile.vibes.length;
  const hit = matches + vibeMatches;
  return total === 0 ? 0.5 : Math.min(1, hit / Math.max(1, total * 0.5));
}

function proximityScore(
  item: DiscoveryItem,
  ctx: RankingContext
): number {
  const dist = haversineMeters(ctx.userLat, ctx.userLng, item.latitude, item.longitude);
  if (dist > ctx.radiusMeters) return 0;
  return 1 - dist / ctx.radiusMeters;
}

function timeFit(item: DiscoveryItem, timeWindow: string): number {
  if (!item.startAt) return 0.6;
  const start = new Date(item.startAt);
  const now = new Date();
  const hoursUntil = (start.getTime() - now.getTime()) / (1000 * 60 * 60);

  switch (timeWindow) {
    case "now":
      return hoursUntil <= 2 && hoursUntil >= -1 ? 1 : Math.max(0, 1 - Math.abs(hoursUntil) / 24);
    case "tonight":
      return hoursUntil >= 0 && hoursUntil <= 12 ? 1 : Math.max(0, 0.5 - Math.abs(hoursUntil) / 48);
    case "weekend":
      return start.getDay() === 0 || start.getDay() === 6 ? 1 : 0.4;
    default:
      return hoursUntil >= 0 ? Math.max(0.3, 1 - hoursUntil / 168) : 0.2;
  }
}

function budgetFit(item: DiscoveryItem, profile: UserProfile): number {
  const price = item.priceMax ?? item.priceMin ?? 0;
  if (price <= profile.budgetMax) {
    if (price >= profile.budgetMin) return 1;
    return 0.9;
  }
  const over = price - profile.budgetMax;
  return Math.max(0, 1 - over / Math.max(profile.budgetMax, 50));
}

function freshnessScore(item: DiscoveryItem): number {
  const verified = new Date(item.lastVerifiedAt).getTime();
  const ageDays = (Date.now() - verified) / (1000 * 60 * 60 * 24);
  return Math.max(0, 1 - ageDays / 30);
}

function qualityScore(item: DiscoveryItem): number {
  let score = 0;
  if (item.title.length > 3) score += 0.25;
  if (item.description.length > 20) score += 0.25;
  if (item.imageUrl) score += 0.2;
  if (item.address) score += 0.15;
  if (item.sourceUrl) score += 0.15;
  return Math.min(1, score);
}

function noveltyScore(item: DiscoveryItem, profile: UserProfile): number {
  const overlap = item.categories.filter((c) => profile.interests.includes(c)).length;
  return 1 - overlap / Math.max(1, item.categories.length);
}

function communityValueScore(item: DiscoveryItem): number {
  if (item.type === "volunteer") return 1;
  if (item.categories.includes("volunteering")) return 0.8;
  return 0.3;
}

export function scoreCandidate(
  item: DiscoveryItem,
  profile: UserProfile,
  ctx: RankingContext
): ScoreBreakdown | null {
  const dist = haversineMeters(ctx.userLat, ctx.userLng, item.latitude, item.longitude);

  if (dist > ctx.radiusMeters) return null;
  if (ctx.excludedItemIds.has(item.id)) return null;
  if (ctx.dislikedItemIds.has(item.id)) return null;

  if (item.endAt && new Date(item.endAt) < new Date()) return null;

  let repeatPenalty = 0;
  if (ctx.recentlyShownItemIds.has(item.id)) repeatPenalty = 0.4;

  let exclusionPenalty = 0;
  const venue = item.venueName?.toLowerCase() ?? "";
  if (venue && ctx.sessionVenueNames.has(venue)) exclusionPenalty = 0.5;

  let staleDataPenalty = 0;
  const ageDays = (Date.now() - new Date(item.lastVerifiedAt).getTime()) / (1000 * 60 * 60 * 24);
  if (ageDays > 14) staleDataPenalty = 0.2;
  if (ageDays > 30) staleDataPenalty = 0.5;

  const breakdown: ScoreBreakdown = {
    interestMatch: interestMatch(item, profile),
    proximityScore: proximityScore(item, ctx),
    timeFit: timeFit(item, ctx.timeWindow),
    budgetFit: budgetFit(item, profile),
    freshnessScore: freshnessScore(item),
    qualityScore: qualityScore(item),
    noveltyScore: noveltyScore(item, profile),
    communityValueScore: communityValueScore(item),
    repeatPenalty,
    exclusionPenalty,
    staleDataPenalty,
    finalScore: 0,
  };

  breakdown.finalScore =
    WEIGHTS.interestMatch * breakdown.interestMatch +
    WEIGHTS.proximityScore * breakdown.proximityScore +
    WEIGHTS.timeFit * breakdown.timeFit +
    WEIGHTS.budgetFit * breakdown.budgetFit +
    WEIGHTS.freshnessScore * breakdown.freshnessScore +
    WEIGHTS.qualityScore * breakdown.qualityScore +
    WEIGHTS.noveltyScore * breakdown.noveltyScore +
    WEIGHTS.communityValueScore * breakdown.communityValueScore -
    repeatPenalty -
    exclusionPenalty -
    staleDataPenalty;

  return breakdown;
}

export function haversineDistanceMeters(
  lat1: number,
  lng1: number,
  lat2: number,
  lng2: number
): number {
  return haversineMeters(lat1, lng1, lat2, lng2);
}

export { haversineMeters };
