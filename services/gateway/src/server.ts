import path from "node:path";
import { fileURLToPath } from "node:url";

import fastifyHttpProxy from "@fastify/http-proxy";
import fastifyStatic from "@fastify/static";
import Fastify from "fastify";

const __dirname = path.dirname(fileURLToPath(import.meta.url));

const SIMWORLD_URL = process.env.SIMWORLD_URL ?? "http://localhost:8001";
const PORT = parseInt(process.env.GATEWAY_PORT ?? "3000", 10);
const HOST = process.env.GATEWAY_HOST ?? "0.0.0.0";

export const app = Fastify({ logger: true });

// ── Static debug page ──────────────────────────────────────────────────
await app.register(fastifyStatic, {
  root: path.join(__dirname, "../public"),
  prefix: "/",
  decorateReply: false,
});

// ── Health check ───────────────────────────────────────────────────────
app.get("/healthz", async () => ({ status: "ok", service: "gateway" }));

// ── Proxy: /api/* → simworld ───────────────────────────────────────────
await app.register(fastifyHttpProxy, {
  upstream: SIMWORLD_URL,
  prefix: "/api",
  rewritePrefix: "",
});

// ── Entrypoint ─────────────────────────────────────────────────────────
if (process.argv[1] === fileURLToPath(import.meta.url)) {
  await app.listen({ port: PORT, host: HOST });
}
