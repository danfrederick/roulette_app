import express from "express";
import cors from "cors";
import helmet from "helmet";
import rateLimit from "express-rate-limit";
import { authMiddleware } from "./middleware/auth.js";
import discoveryRoutes, { shareRouter } from "./routes/discovery.js";

const app = express();
const PORT = process.env.PORT ?? 3000;

app.use(helmet({ contentSecurityPolicy: false }));
app.use(cors());
app.use(express.json());

app.use(
  rateLimit({
    windowMs: 15 * 60 * 1000,
    max: 100,
    standardHeaders: true,
    legacyHeaders: false,
  })
);

app.get("/", (_req, res) => {
  res.json({
    name: "Local Discovery API",
    version: "0.1.0",
    message: "This is the backend API. The roulette UI runs in the iOS app, not in the browser.",
    health: "/health",
    api: "/v1/discovery/sessions",
  });
});

app.get("/health", (_req, res) => {
  res.json({ status: "ok", version: "0.1.0" });
});

app.use("/v1", authMiddleware, discoveryRoutes);
app.use("/r", shareRouter());

app.use((_req, res) => {
  res.status(404).json({ error: "Not found" });
});

app.listen(PORT, () => {
  console.log(JSON.stringify({
    event: "server_started",
    port: PORT,
    timestamp: new Date().toISOString(),
  }));
});

export default app;
