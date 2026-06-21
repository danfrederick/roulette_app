import { z } from "zod";

export const DiscoveryItemSchema = z.object({
  id: z.string(),
  source: z.string(),
  sourceUrl: z.string().url(),
  type: z.enum(["event", "place", "class", "volunteer", "outdoor"]),
  title: z.string(),
  description: z.string(),
  categories: z.array(z.string()),
  vibes: z.array(z.string()),
  imageUrl: z.string().url().nullable(),
  startAt: z.string().nullable(),
  endAt: z.string().nullable(),
  timezone: z.string().nullable(),
  priceMin: z.number().nullable(),
  priceMax: z.number().nullable(),
  currency: z.string().default("USD"),
  venueName: z.string().nullable(),
  address: z.string(),
  latitude: z.number(),
  longitude: z.number(),
  accessibility: z.array(z.string()),
  ageRestriction: z.string().nullable(),
  bookingUrl: z.string().url().nullable(),
  lastVerifiedAt: z.string(),
});

export type DiscoveryItem = z.infer<typeof DiscoveryItemSchema>;

export const GroundedExplanationSchema = z.object({
  headline: z.string(),
  reasons: z.array(z.string()).min(1).max(4),
  confidence: z.enum(["high", "medium", "low"]),
});

export type GroundedExplanation = z.infer<typeof GroundedExplanationSchema>;

export const DisplayCardSchema = DiscoveryItemSchema.extend({
  explanation: GroundedExplanationSchema,
  distanceMeters: z.number(),
  priceLabel: z.string(),
  timingSummary: z.string(),
  typeBadge: z.string(),
});

export type DisplayCard = z.infer<typeof DisplayCardSchema>;

export type LaneRole = "best_fit" | "new_discovery" | "easy_yes";

export interface LaneResult {
  lane: LaneRole;
  selectedItem: DisplayCard;
  animationCandidates: DisplayCard[];
  replacementItemIds: string[];
}

export interface RecommendationSession {
  sessionId: string;
  generatedAt: string;
  expiresAt: string;
  lanes: LaneResult[];
}

export interface UserProfile {
  userId: string;
  interests: string[];
  vibes: string[];
  budgetMin: number;
  budgetMax: number;
  radiusMeters: number;
  accessibilityNeeds: string[];
  preferredDays: string[];
}

export type FeedbackAction =
  | "liked"
  | "saved"
  | "not_interested"
  | "refreshed"
  | "opened_details"
  | "opened_maps"
  | "added_to_calendar"
  | "shared"
  | "reported";

export interface ScoreBreakdown {
  interestMatch: number;
  proximityScore: number;
  timeFit: number;
  budgetFit: number;
  freshnessScore: number;
  qualityScore: number;
  noveltyScore: number;
  communityValueScore: number;
  repeatPenalty: number;
  exclusionPenalty: number;
  staleDataPenalty: number;
  finalScore: number;
}

export const INTEREST_TAGS = [
  "live_music",
  "art",
  "fitness",
  "outdoors",
  "coffee",
  "museums",
  "volunteering",
  "food",
  "classes",
  "nightlife",
  "family_friendly",
] as const;

export const VIBE_TAGS = [
  "calm",
  "social",
  "low_cost",
  "spontaneous",
  "low_pressure",
  "energetic",
] as const;
