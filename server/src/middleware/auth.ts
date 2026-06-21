import type { Request, Response, NextFunction } from "express";

export interface AuthRequest extends Request {
  userId?: string;
}

/** MVP auth: accepts Bearer token or X-User-Id header for development. */
export function authMiddleware(req: AuthRequest, res: Response, next: NextFunction): void {
  const authHeader = req.headers.authorization;
  const devUserId = req.headers["x-user-id"] as string | undefined;

  if (devUserId) {
    req.userId = devUserId;
    next();
    return;
  }

  if (authHeader?.startsWith("Bearer ")) {
    const token = authHeader.slice(7);
    // MVP tokens from Sign in with Apple (user_*) or guest preview (guest_*)
    if (token.startsWith("user_") || token.startsWith("guest_")) {
      req.userId = token;
      next();
      return;
    }
  }

  // Guest preview allowed for read-only share pages; discovery requires auth
  if (req.path.startsWith("/r/")) {
    next();
    return;
  }

  if (req.method === "GET" && req.path === "/health") {
    next();
    return;
  }

  // Allow unauthenticated profile bootstrap with generated guest ID
  if (!authHeader && !devUserId) {
    req.userId = `guest_${Date.now()}`;
    next();
    return;
  }

  res.status(401).json({ error: "Unauthorized" });
}
