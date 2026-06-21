import { v4 as uuidv4 } from "uuid";
import type {
  DiscoveryItem,
  FeedbackAction,
  RecommendationSession,
  UserProfile,
} from "../models/types.js";
import { getAllCandidates, getCandidateById } from "../providers/mockChicagoProvider.js";
import { refreshLane, selectThreeLanes } from "../services/selection.js";
import type { RankingContext } from "../services/ranker.js";

interface StoredSession {
  session: RecommendationSession;
  shownItemIds: string[];
  userId: string;
}

const sessions = new Map<string, StoredSession>();
const userProfiles = new Map<string, UserProfile>();
const feedbackStore = new Map<string, string[]>();
const savedItems = new Map<string, Set<string>>();
const shareLinks = new Map<string, string>();

const DEFAULT_PROFILE: Omit<UserProfile, "userId"> = {
  interests: ["outdoors", "food", "art"],
  vibes: ["social", "low_pressure"],
  budgetMin: 0,
  budgetMax: 50,
  radiusMeters: 8000,
  accessibilityNeeds: [],
  preferredDays: ["friday", "saturday", "sunday"],
};

export function getOrCreateProfile(userId: string): UserProfile {
  const existing = userProfiles.get(userId);
  if (existing) return existing;
  const profile: UserProfile = { userId, ...DEFAULT_PROFILE };
  userProfiles.set(userId, profile);
  return profile;
}

export function updateProfile(userId: string, updates: Partial<UserProfile>): UserProfile {
  const current = getOrCreateProfile(userId);
  const updated = { ...current, ...updates, userId };
  userProfiles.set(userId, updated);
  return updated;
}

function buildContext(
  profile: UserProfile,
  lat: number,
  lng: number,
  timeWindow: string,
  userId: string,
  sessionVenueNames = new Set<string>()
): RankingContext {
  const disliked = feedbackStore.get(`${userId}:not_interested`) ?? [];
  const recent = feedbackStore.get(`${userId}:recent_shown`) ?? [];

  return {
    userLat: lat,
    userLng: lng,
    radiusMeters: profile.radiusMeters,
    timeWindow,
    excludedItemIds: new Set<string>(),
    excludedVenueNames: new Set<string>(),
    dislikedItemIds: new Set(disliked),
    recentlyShownItemIds: new Set(recent),
    sessionVenueNames,
  };
}

export function createDiscoverySession(
  userId: string,
  lat: number,
  lng: number,
  timeWindow: string,
  radiusMeters?: number
): RecommendationSession {
  const profile = getOrCreateProfile(userId);
  if (radiusMeters) profile.radiusMeters = radiusMeters;

  const items = getAllCandidates();
  const ctx = buildContext(profile, lat, lng, timeWindow, userId);
  const { lanes } = selectThreeLanes(items, profile, ctx);

  if (lanes.length === 0) {
    throw new Error("NO_RESULTS");
  }

  const sessionId = `rec_session_${uuidv4().slice(0, 8)}`;
  const now = new Date();
  const session: RecommendationSession = {
    sessionId,
    generatedAt: now.toISOString(),
    expiresAt: new Date(now.getTime() + 15 * 60 * 1000).toISOString(),
    lanes,
  };

  const shownIds = lanes.map((l) => l.selectedItem.id);
  sessions.set(sessionId, { session, shownItemIds: shownIds, userId });

  const recent = feedbackStore.get(`${userId}:recent_shown`) ?? [];
  feedbackStore.set(`${userId}:recent_shown`, [...recent, ...shownIds]);

  return session;
}

export function getSession(sessionId: string): StoredSession | undefined {
  return sessions.get(sessionId);
}

export function refreshSessionLane(
  sessionId: string,
  laneId: string
): RecommendationSession | null {
  const stored = sessions.get(sessionId);
  if (!stored) return null;

  const lane = stored.session.lanes.find((l) => l.lane === laneId);
  if (!lane) return null;

  const profile = getOrCreateProfile(stored.userId);
  const ctx = buildContext(
    profile,
    lane.selectedItem.latitude,
    lane.selectedItem.longitude,
    "tonight",
    stored.userId
  );

  ctx.excludedItemIds = new Set(stored.shownItemIds);
  ctx.excludedItemIds.add(lane.selectedItem.id);

  const items = getAllCandidates();
  const refreshed = refreshLane(items, profile, ctx, lane.lane as "best_fit" | "new_discovery" | "easy_yes", lane.selectedItem.id);

  if (!refreshed) return stored.session;

  const newLanes = stored.session.lanes.map((l) =>
    l.lane === laneId ? refreshed : l
  );

  stored.session = { ...stored.session, lanes: newLanes };
  stored.shownItemIds = newLanes.map((l) => l.selectedItem.id);
  sessions.set(sessionId, stored);

  return stored.session;
}

export function getItemDetails(itemId: string): (DiscoveryItem & { isPossiblyStale: boolean }) | null {
  const item = getCandidateById(itemId);
  if (!item) return null;

  const ageDays = (Date.now() - new Date(item.lastVerifiedAt).getTime()) / (1000 * 60 * 60 * 24);
  return { ...item, isPossiblyStale: ageDays > 14 };
}

export function recordFeedback(
  userId: string,
  itemId: string,
  action: FeedbackAction
): void {
  const key = `${userId}:${action}`;
  const existing = feedbackStore.get(key) ?? [];
  if (!existing.includes(itemId)) {
    feedbackStore.set(key, [...existing, itemId]);
  }

  if (action === "saved") {
    const saves = savedItems.get(userId) ?? new Set();
    saves.add(itemId);
    savedItems.set(userId, saves);
  }

  if (action === "not_interested") {
    const dislikes = feedbackStore.get(`${userId}:not_interested`) ?? [];
    feedbackStore.set(`${userId}:not_interested`, [...dislikes, itemId]);
  }
}

export function getSavedItems(userId: string): DiscoveryItem[] {
  const ids = savedItems.get(userId) ?? new Set();
  return [...ids].map((id) => getCandidateById(id)).filter(Boolean) as DiscoveryItem[];
}

export function createShareLink(itemId: string): string {
  const shareId = uuidv4().slice(0, 12);
  shareLinks.set(shareId, itemId);
  return shareId;
}

export function getShareItem(shareId: string): DiscoveryItem | undefined {
  const itemId = shareLinks.get(shareId);
  if (!itemId) return undefined;
  return getCandidateById(itemId);
}

export function clearUserData(userId: string): void {
  userProfiles.delete(userId);
  savedItems.delete(userId);
  for (const key of feedbackStore.keys()) {
    if (key.startsWith(userId)) feedbackStore.delete(key);
  }
}
