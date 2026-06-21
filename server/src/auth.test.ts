import { describe, it, expect, vi } from "vitest";
import type { Response, NextFunction } from "express";
import { authMiddleware, type AuthRequest } from "./middleware/auth.js";

function mockReq(overrides: Partial<AuthRequest> = {}): AuthRequest {
  return {
    headers: {},
    method: "POST",
    path: "/discovery/sessions",
    ...overrides,
  } as AuthRequest;
}

function mockRes() {
  const res = {
    statusCode: 200,
    body: null as unknown,
    status(code: number) {
      this.statusCode = code;
      return this;
    },
    json(payload: unknown) {
      this.body = payload;
      return this;
    },
  };
  return res as Response & { statusCode: number; body: unknown };
}

describe("authMiddleware", () => {
  it("accepts guest bearer tokens", () => {
    const req = mockReq({
      headers: { authorization: "Bearer guest_abc12345" },
    });
    const res = mockRes();
    const next = vi.fn();

    authMiddleware(req, res, next as NextFunction);

    expect(next).toHaveBeenCalled();
    expect(req.userId).toBe("guest_abc12345");
    expect(res.statusCode).toBe(200);
  });

  it("accepts user bearer tokens", () => {
    const req = mockReq({
      headers: { authorization: "Bearer user_apple_id" },
    });
    const res = mockRes();
    const next = vi.fn();

    authMiddleware(req, res, next as NextFunction);

    expect(next).toHaveBeenCalled();
    expect(req.userId).toBe("user_apple_id");
  });

  it("returns 401 for invalid bearer tokens", () => {
    const req = mockReq({
      headers: { authorization: "Bearer invalid_token" },
    });
    const res = mockRes();
    const next = vi.fn();

    authMiddleware(req, res, next as NextFunction);

    expect(next).not.toHaveBeenCalled();
    expect(res.statusCode).toBe(401);
    expect(res.body).toEqual({ error: "Unauthorized" });
  });
});
