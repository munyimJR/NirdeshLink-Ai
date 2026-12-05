import express, {
  type ErrorRequestHandler,
  type Request,
  type Response,
} from "express";
import { rateLimit } from "express-rate-limit";
import { z } from "zod";
import { id, now, type Transaction } from "./db.js";
import {
  review,
  workspace,
  active,
  cutoff,
  guideRows,
  visibleVideos,
  registerSource,
  audit,
  putService,
  submitVideo,
  importVersion,
  reconfirm,
  reviewWindowDays,
} from "./content.js";
import { principals, authorize, internal, trustProxy } from "./security.js";
import { answer, aiCall } from "./rag.js";
import { pageSchema, Problem, reconfirmSchema } from "./validation.js";
import { contract } from "./contract.js";

// Requests per minute from one client address across the whole public API.
export const publicRateLimit = 600;
export function createApp(tx: Transaction, postgres = false) {
  reviewWindowDays(); // Reject a bad REVIEW_WINDOW_DAYS at startup, not on a request.
  const app = express();
  app.disable("x-powered-by");
  app.set("trust proxy", trustProxy());
  const users = principals(),
    read = authorize(users, ["admin", "reviewer", "editor"]),
    edit = authorize(users, ["admin", "editor"]),
    publish = authorize(users, ["admin", "reviewer"]),
    admin = authorize(users, ["admin"]);
  const origins = (
    process.env.CORS_ORIGINS ??
    "http://localhost:5173,http://127.0.0.1:5173,http://localhost:8181"
  )
    .split(",")
    .map((s) => s.trim());
  app.use((req, res, next) => {
    res.locals.requestId = id();
    res.set("X-Request-Id", res.locals.requestId);
    res.set("Cache-Control", "no-store");
    res.set("X-Content-Type-Options", "nosniff");
    const origin = req.get("Origin");
    if (origin) {
      if (!origins.includes(origin))
        return next(new Problem(403, "Origin unavailable"));
      res.set("Access-Control-Allow-Origin", origin);
      res.vary("Origin");
      res.set("Access-Control-Allow-Headers", "Authorization,Content-Type");
      res.set("Access-Control-Allow-Methods", "GET,POST,OPTIONS");
    }
    if (req.method === "OPTIONS") {
      res.sendStatus(204);
      return;
    }
    next();
  });
  const limit = (max: number) =>
    rateLimit({
      windowMs: 60000,
      limit: max,
      standardHeaders: "draft-7",
      legacyHeaders: false,
      handler: (_req, res) =>
        res
          .status(429)
          .json({
            error: "Too many requests",
            requestId: res.locals.requestId,
          }),
    });
  const out = (res: Response, data: unknown, meta?: unknown) =>
    res.json({
      data,
      requestId: res.locals.requestId,
      ...(meta ? { meta } : {}),
    });
  app.get("/health", (_req, res) => out(res, { status: "ok" }));
  app.get("/openapi.json", (_req, res) => res.json(contract()));
  // Every public route shares this allowance, including the catalogue, guide,
  // video and update reads that had none. Admin, AI and search add tighter ones.
  app.use("/api/v1", limit(publicRateLimit));
  app.use("/api/v1/admin", limit(90), read);
  app.use("/internal", (req, _res, next) => {
    internal(req);
    next();
  });
  app.use("/api/v1/ai", limit(24));
  app.use("/api/v1/search", limit(90));
  app.use(express.json({ limit: "512kb" }));
  const api = express.Router();
  app.use("/api/v1", api);
  api.get("/capabilities", (_req, res) =>
    out(res, {
      speech: process.env.WHISPER_MODEL_DIR
        ? "development"
        : process.env.ASR_MODEL
          ? "configured"
          : "unconfigured",
    }),
  );
  const listServices = async (req: Request, res: Response) => {
    const { limit, offset, q } = pageSchema.parse(req.query);
    const rows = await tx((db) =>
      db(
        "SELECT services.*,(SELECT MAX(v.reviewed_at) FROM versions v JOIN official_sources s ON s.id=v.source_id WHERE s.service=services.slug AND " +
          active +
          ") AS last_reviewed FROM services ORDER BY CASE slug WHEN 'passport' THEN 0 WHEN 'nid' THEN 1 WHEN 'birth' THEN 2 WHEN 'driving' THEN 3 WHEN 'tax' THEN 4 ELSE 5 END,en",
        [cutoff()],
      ),
    );
    const terms = q.toLowerCase().trim().split(/\s+/);
    const matches = rows.filter((s) =>
      terms.every((t) =>
        [s.en, s.bn, s.aliases, s.slug].join(" ").toLowerCase().includes(t),
      ),
    );
    out(res, matches.slice(offset, offset + limit), {
      limit,
      offset,
      total: matches.length,
    });
  };
  api.get("/services", listServices);
  api.get("/search", listServices);
  api.get("/services/:slug", async (req, res) => {
    const [service] = await tx((q) =>
      q("SELECT * FROM services WHERE slug=?", [req.params.slug]),
    );
    if (!service) throw new Problem(404, "Unknown service");
    out(res, service);
  });
  api.get("/services/:slug/guides", async (req, res) =>
    out(
      res,
      await tx((q) =>
        q(
          guideRows +
            " WHERE " +
            active +
            " AND s.service=? ORDER BY v.section",
          [cutoff(), req.params.slug],
        ),
      ),
    ),
  );
  api.get("/sources/:id", async (req, res) => {
    const [source] = await tx((q) =>
      q(
        "SELECT s.*,v.reviewed_at FROM official_sources s JOIN versions v ON v.source_id=s.id WHERE s.id=? AND " +
          active +
          " ORDER BY v.reviewed_at DESC LIMIT 1",
        [req.params.id, cutoff()],
      ),
    );
    if (!source) throw new Problem(404, "Source unavailable");
    out(res, source);
  });
  api.get(["/videos", "/services/:slug/videos"], async (req, res) => {
    const { limit, offset } = pageSchema.parse(req.query),
      slug = req.params.slug as string | undefined;
    out(
      res,
      await tx((q) =>
        q(
          "SELECT * FROM videos WHERE " +
            visibleVideos +
            (slug ? " AND service=?" : "") +
            " ORDER BY reviewed_at DESC LIMIT ? OFFSET ?",
          [cutoff(), ...(slug ? [slug] : []), limit, offset],
        ),
      ),
      { limit, offset },
    );
  });
  api.get("/updates", async (req, res) => {
    const { limit, offset } = pageSchema.parse(req.query);
    out(
      res,
      await tx((q) =>
        q(
          "SELECT s.title,s.service,v.section,v.reviewed_at FROM versions v JOIN official_sources s ON s.id=v.source_id WHERE " +
            active +
            " ORDER BY v.reviewed_at DESC LIMIT ? OFFSET ?",
          [cutoff(), limit, offset],
        ),
      ),
      { limit, offset },
    );
  });
  api.post("/ai/chat", async (req, res) =>
    out(res, await answer(tx, req.body, postgres)),
  );
  api.post(
    "/ai/voice/transcribe",
    express.raw({ type: "application/octet-stream", limit: 2000000 }),
    async (req, res) => {
      const language = z.enum(["bn", "en"]).parse(req.query.language);
      if (
        !Buffer.isBuffer(req.body) ||
        req.body.length < 320 ||
        req.body.length % 2
      )
        throw new Problem(422, "Expected mono 16 kHz signed 16-bit PCM");
      out(
        res,
        await aiCall("/transcribe", {
          pcm: req.body.toString("base64"),
          language,
        }),
      );
    },
  );
  api.post("/ai/voice/speak", async (req, res) => {
    const payload = z
      .object({
        text: z.string().trim().min(1).max(4000),
        language: z.enum(["en", "bn"]),
      })
      .parse(req.body);
    res.type("audio/mpeg").send(await aiCall("/speak", payload, true));
  });
  api.get("/admin/workspace", async (_req, res) =>
    out(res, {
      ...(await tx(workspace)),
      role: res.locals.role,
      window_days: reviewWindowDays(),
    }),
  );
  api.post("/admin/services", admin, async (req, res) =>
    out(res, await tx((q) => putService(q, req.body, res.locals.actor), true)),
  );
  api.post("/admin/sources", admin, async (req, res) =>
    out(
      res,
      await tx((q) => registerSource(q, req.body, res.locals.actor), true),
    ),
  );
  api.post("/admin/sources/:id/settings",admin,async(req,res)=>{
    const sourceId=z.uuid().parse(req.params.id);
    const settings=z.object({kind:z.enum(["html","pdf","api","manual"]),enabled:z.boolean()}).parse(req.body);
    await tx(async q=>{
      if(!(await q("SELECT id FROM official_sources WHERE id=?",[sourceId])).length)throw new Problem(404,"Unknown source");
      await q("UPDATE official_sources SET kind=? WHERE id=?",[settings.kind,sourceId]);
      await q("INSERT INTO source_options VALUES(?,?) ON CONFLICT(source_id) DO UPDATE SET enabled=excluded.enabled",[sourceId,settings.enabled?1:0]);
      await audit(q,"source",sourceId,(settings.enabled?"enabled":"paused")+" / "+settings.kind,res.locals.actor);
    },true);out(res,settings);
  });
  api.post("/admin/documents", edit, async (req, res) =>
    out(
      res,
      await tx((q) => importVersion(q, req.body, res.locals.actor), true),
    ),
  );
  api.get("/admin/documents/:id/chunks", async (req, res) =>
    out(
      res,
      await tx((q) =>
        q(
          "SELECT id,ordinal,body,embedding_model FROM document_chunks WHERE version_id=? ORDER BY ordinal",
          [req.params.id],
        ),
      ),
    ),
  );
  api.post("/admin/videos", edit, async (req, res) =>
    out(res, await tx((q) => submitVideo(q, req.body, res.locals.actor), true)),
  );
  api.post("/admin/review", publish, async (req, res) => {
    const p = z
      .object({
        entity: z.enum(["document", "video"]),
        id: z.uuid(),
        action: z.enum(["approved", "rejected"]),
        available: z.boolean().default(false),
      })
      .parse(req.body);
    out(
      res,
      await tx(
        (q) =>
          review(q, p.entity, p.id, p.action, res.locals.actor, p.available),
        true,
      ),
    );
  });
  api.post("/admin/reconfirm", publish, async (req, res) => {
    const p = reconfirmSchema.parse(req.body);
    out(
      res,
      await tx(
        (q) => reconfirm(q, p.entity, p.id, res.locals.actor, p.available),
        true,
      ),
    );
  });
  app.get("/internal/jobs", async (_req, res) =>
    out(
      res,
      await tx(async (q) => ({
        sources: await q(
          "SELECT s.*,snap.digest AS last_digest FROM official_sources s LEFT JOIN source_snapshots snap ON snap.source_id=s.id LEFT JOIN source_options opt ON opt.source_id=s.id WHERE s.kind!='manual' AND COALESCE(opt.enabled,1)=1",
        ),
        videos: await q(
          "SELECT id,youtube_id FROM videos WHERE status='approved'",
        ),
        chunks:
          postgres && process.env.EMBEDDING_MODEL
            ? await q(
                "SELECT c.id,c.body FROM document_chunks c JOIN versions v ON v.id=c.version_id WHERE " +
                  active +
                  " AND (c.embedding_model IS NULL OR c.embedding_model<>?) LIMIT 200",
                [cutoff(), process.env.EMBEDDING_MODEL],
              )
            : [],
      })),
    ),
  );
  app.post("/internal/snapshot", async (req, res) => {
    const p = z
      .object({
        source_id: z.uuid(),
        digest: z.string().regex(/^[0-9a-f]{64}$/),
        body_en: z.string().max(60000),
        body_bn: z.string().max(60000),
      })
      .parse(req.body);
    out(
      res,
      await tx(async (q) => {
        const [previous] = await q(
          "SELECT digest FROM source_snapshots WHERE source_id=?",
          [p.source_id],
        );
        if (previous?.digest === p.digest) return { changed: false };
        await importVersion(
          q,
          { ...p, section: "overview", locator: "Monitored source" },
          "monitor",
        );
        await q(
          "INSERT INTO source_snapshots VALUES(?,?,?) ON CONFLICT(source_id) DO UPDATE SET digest=excluded.digest,retrieved_at=excluded.retrieved_at",
          [p.source_id, p.digest, now()],
        );
        return { changed: true };
      }, true),
    );
  });
  app.post("/internal/import", async (req, res) =>
    out(res, await tx((q) => importVersion(q, req.body, "monitor"), true)),
  );
  app.post("/internal/check", async (req, res) => {
    const p = z
      .object({
        source_id: z.uuid(),
        outcome: z.enum([
          "checked",
          "changed",
          "blocked",
          "failed",
          "manual_required",
        ]),
      })
      .parse(req.body);
    await tx(
      (q) =>
        q("INSERT INTO source_checks VALUES(?,?,?,?)", [
          id(),
          p.source_id,
          p.outcome,
          now(),
        ]),
      true,
    );
    out(res, { recorded: true });
  });
  app.post("/internal/video", async (req, res) => {
    const v = z
      .object({
        id: z.uuid(),
        availability: z.enum(["available", "unavailable"]),
      })
      .parse(req.body);
    await tx(
      (q) =>
        q("UPDATE videos SET availability=?,checked_at=? WHERE id=?", [
          v.availability,
          now(),
          v.id,
        ]),
      true,
    );
    out(res, { recorded: true });
  });
  app.post("/internal/embedding", async (req, res) => {
    if (!postgres) throw new Problem(409, "PostgreSQL required");
    const p = z
      .object({
        id: z.uuid(),
        model: z.string().min(1),
        vector: z.array(z.number().finite()).min(1).max(8192),
      })
      .parse(req.body);
    if (p.model !== process.env.EMBEDDING_MODEL)
      throw new Problem(422, "Model mismatch");
    await tx(
      (q) =>
        q(
          "UPDATE document_chunks SET embedding=CAST(? AS vector),embedding_model=? WHERE id=?",
          [JSON.stringify(p.vector), p.model, p.id],
        ),
      true,
    );
    out(res, { recorded: true });
  });
  app.use((_req, _res, next) => next(new Problem(404, "Route unavailable")));
  const errors: ErrorRequestHandler = (e, _req, res, _next) => {
    const status =
      e instanceof Problem
        ? e.status
        : e instanceof z.ZodError
          ? 422
          : e.status === 413
            ? 413
            : e.status === 400
              ? 400
              : 500;
    if (status >= 500)
      console.error(
        JSON.stringify({
          event: "request_failed",
          status,
          requestId: res.locals.requestId,
        }),
      );
    res
      .status(status)
      .json({
        error:
          e instanceof Problem
            ? e.message
            : e instanceof z.ZodError
              ? "Invalid input: " +
                e.issues.map((x) => x.path.join(".")).join(", ")
              : status === 413
                ? "Request too large"
                : status === 400
                  ? "Invalid request"
                  : "Service error",
        requestId: res.locals.requestId,
      });
  };
  app.use(errors);
  return app;
}
