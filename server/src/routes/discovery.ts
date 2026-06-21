import { Router } from "express";
import { z } from "zod";
import type { AuthRequest } from "../middleware/auth.js";
import {
  createDiscoverySession,
  createShareLink,
  getItemDetails,
  getOrCreateProfile,
  getSavedItems,
  getSession,
  getShareItem,
  recordFeedback,
  refreshSessionLane,
  updateProfile,
  clearUserData,
} from "../store/memoryStore.js";
import { createDemoSession } from "../demo/demoSession.js";

const router = Router();

const CreateSessionSchema = z.object({
  location: z.object({
    latitude: z.number().min(-90).max(90),
    longitude: z.number().min(-180).max(180),
    precision: z.enum(["approximate", "precise"]).default("approximate"),
  }),
  timeWindow: z.enum(["now", "tonight", "weekend", "anytime"]).default("tonight"),
  radiusMeters: z.number().min(500).max(50000).default(8000),
  refreshMode: z.enum(["all", "single"]).optional(),
});

const FeedbackSchema = z.object({
  sessionId: z.string().optional(),
  itemId: z.string(),
  action: z.enum([
    "liked",
    "saved",
    "not_interested",
    "refreshed",
    "opened_details",
    "opened_maps",
    "added_to_calendar",
    "shared",
    "reported",
  ]),
  sourceSurface: z.string().optional(),
});

const ProfileSchema = z.object({
  interests: z.array(z.string()).optional(),
  vibes: z.array(z.string()).optional(),
  budgetMin: z.number().optional(),
  budgetMax: z.number().optional(),
  radiusMeters: z.number().optional(),
  accessibilityNeeds: z.array(z.string()).optional(),
  preferredDays: z.array(z.string()).optional(),
});

router.get("/demo/session", (_req: AuthRequest, res) => {
  res.json(createDemoSession());
});

router.post("/discovery/sessions", (req: AuthRequest, res) => {
  const parsed = CreateSessionSchema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: "Invalid request", details: parsed.error.flatten() });
    return;
  }

  try {
    const session = createDiscoverySession(
      req.userId!,
      parsed.data.location.latitude,
      parsed.data.location.longitude,
      parsed.data.timeWindow,
      parsed.data.radiusMeters
    );
    res.json(session);
  } catch (err) {
    if (err instanceof Error && err.message === "NO_RESULTS") {
      res.status(404).json({
        error: "NO_RESULTS",
        message: "No activities found nearby. Try a larger radius or different time.",
      });
      return;
    }
    res.status(500).json({ error: "Failed to create discovery session" });
  }
});

router.post("/discovery/sessions/:sessionId/lanes/:laneId/refresh", (req: AuthRequest, res) => {
  const { sessionId, laneId } = req.params;
  const stored = getSession(sessionId);
  if (!stored || stored.userId !== req.userId) {
    res.status(404).json({ error: "Session not found" });
    return;
  }

  const session = refreshSessionLane(sessionId, laneId);
  if (!session) {
    res.status(404).json({ error: "Could not refresh lane" });
    return;
  }

  recordFeedback(req.userId!, stored.session.lanes.find((l) => l.lane === laneId)?.selectedItem.id ?? "", "refreshed");
  res.json(session);
});

router.get("/discovery/items/:itemId", (req: AuthRequest, res) => {
  const item = getItemDetails(req.params.itemId);
  if (!item) {
    res.status(404).json({ error: "Item not found" });
    return;
  }
  res.json(item);
});

router.post("/discovery/feedback", (req: AuthRequest, res) => {
  const parsed = FeedbackSchema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: "Invalid feedback", details: parsed.error.flatten() });
    return;
  }

  recordFeedback(req.userId!, parsed.data.itemId, parsed.data.action);
  res.json({ ok: true });
});

router.get("/profile", (req: AuthRequest, res) => {
  res.json(getOrCreateProfile(req.userId!));
});

router.put("/profile", (req: AuthRequest, res) => {
  const parsed = ProfileSchema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: "Invalid profile", details: parsed.error.flatten() });
    return;
  }
  res.json(updateProfile(req.userId!, parsed.data));
});

router.get("/saved", (req: AuthRequest, res) => {
  res.json({ items: getSavedItems(req.userId!) });
});

router.post("/discovery/items/:itemId/share", (req: AuthRequest, res) => {
  const item = getItemDetails(req.params.itemId);
  if (!item) {
    res.status(404).json({ error: "Item not found" });
    return;
  }
  const shareId = createShareLink(item.id);
  recordFeedback(req.userId!, item.id, "shared");
  res.json({
    shareId,
    url: `/r/${shareId}`,
  });
});

router.delete("/account", (req: AuthRequest, res) => {
  clearUserData(req.userId!);
  res.json({ ok: true });
});

export default router;

export function shareRouter(): Router {
  const share = Router();

  share.get("/:shareId", (req, res) => {
    const item = getShareItem(req.params.shareId);
    if (!item) {
      res.status(404).send(renderSharePage(null));
      return;
    }
    res.send(renderSharePage(item));
  });

  return share;
}

function renderSharePage(item: ReturnType<typeof getShareItem>): string {
  if (!item) {
    return `<!DOCTYPE html><html><body><h1>Not found</h1><p>This activity link may have expired.</p></body></html>`;
  }

  return `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>${escapeHtml(item.title)} — Local Discovery</title>
  <style>
    body { font-family: -apple-system, sans-serif; max-width: 600px; margin: 2rem auto; padding: 0 1rem; }
    img { width: 100%; border-radius: 12px; }
    .badge { display: inline-block; background: #e8f0fe; color: #1a56db; padding: 4px 10px; border-radius: 20px; font-size: 0.85rem; }
    .source { color: #666; font-size: 0.9rem; margin-top: 2rem; }
  </style>
</head>
<body>
  ${item.imageUrl ? `<img src="${escapeHtml(item.imageUrl)}" alt="">` : ""}
  <p class="badge">${escapeHtml(item.type)}</p>
  <h1>${escapeHtml(item.title)}</h1>
  <p>${escapeHtml(item.description)}</p>
  <p><strong>Where:</strong> ${escapeHtml(item.address)}</p>
  <p><a href="${escapeHtml(item.sourceUrl)}">View on ${escapeHtml(item.source)}</a></p>
  <p class="source">Data provided by ${escapeHtml(item.source)}. Last verified ${escapeHtml(item.lastVerifiedAt)}.</p>
</body>
</html>`;
}

function escapeHtml(s: string): string {
  return s
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;");
}
