import { createHash } from "node:crypto";
import { id, now, type Query, type Row } from "./db.js";
import {
  Problem,
  documentSchema,
  sourceSchema,
  videoSchema,
  serviceSchema,
} from "./validation.js";

export const active = "v.status='approved' AND v.reviewed_at>=? AND NOT EXISTS (SELECT 1 FROM source_options opt WHERE opt.source_id=v.source_id AND opt.enabled=0)";
// How long approved content stays public after its last human review.
export function reviewWindowDays() {
  const raw = process.env.REVIEW_WINDOW_DAYS?.trim();
  if (!raw) return 90;
  const days = Number(raw);
  if (!/^\d+$/.test(raw) || days < 1 || days > 365)
    throw Error("REVIEW_WINDOW_DAYS must be a whole number from 1 to 365");
  return days;
}
export const cutoff = () =>
  new Date(Date.now() - reviewWindowDays() * 86400000).toISOString();
export const guideRows =
  "SELECT v.*,s.title,s.authority,s.url,s.service FROM versions v JOIN official_sources s ON s.id=v.source_id";
export const visibleVideos =
  "status='approved' AND availability='available' AND checked_at>=?";
export async function audit(
  q: Query,
  entity: string,
  target: string,
  action: string,
  actor: string,
) {
  await q("INSERT INTO review_events VALUES(?,?,?,?,?,?)", [
    id(),
    entity,
    target,
    action,
    actor,
    now(),
  ]);
}
export async function putService(q: Query, body: unknown, actor: string) {
  const s = serviceSchema.parse(body);
  await q(
    "INSERT INTO services VALUES(?,?,?,?,?,?,?,?,?) ON CONFLICT(slug) DO UPDATE SET en=excluded.en,bn=excluded.bn,category_en=excluded.category_en,category_bn=excluded.category_bn,authority_en=excluded.authority_en,authority_bn=excluded.authority_bn,portal=excluded.portal,aliases=excluded.aliases",
    Object.values(s),
  );
  await audit(q, "service", s.slug, "saved", actor);
  return s;
}
async function requireService(q: Query, slug: string) {
  if (!(await q("SELECT slug FROM services WHERE slug=?", [slug])).length)
    throw new Problem(404, "Unknown service");
}
export async function registerSource(q: Query, body: unknown, actor: string) {
  const s = sourceSchema.parse(body);
  await requireService(q, s.service);
  const [exists] = await q("SELECT * FROM official_sources WHERE url=?", [
    s.url,
  ]);
  if (exists) {
    if (exists.service !== s.service)
      throw new Problem(409, "URL belongs to another service");
    return exists;
  }
  const row = { id: id(), ...s, created_at: now() };
  await q(
    "INSERT INTO official_sources (id,service,title,authority,url,kind,created_at) VALUES(?,?,?,?,?,?,?)",
    Object.values(row),
  );
  await audit(q, "source", row.id, "registered", actor);
  return row;
}
export function passages(text: string): string[] {
  const out: string[] = [];
  let current = "";
  for (const para of text
    .replace(/\r/g, "")
    .split(/\n\s*\n/)
    .map((x) => x.trim())
    .filter(Boolean)) {
    if (current.length + para.length > 1800 && current) {
      out.push(current);
      current = "";
    }
    current += (current ? "\n\n" : "") + para;
  }
  if (current) out.push(current);
  return out;
}
export async function importVersion(q: Query, body: unknown, actor: string) {
  const d = documentSchema.parse(body);
  if (
    !(await q("SELECT id FROM official_sources WHERE id=?", [d.source_id]))
      .length
  )
    throw new Problem(404, "Unknown source");
  const digest = createHash("sha256").update(JSON.stringify(d)).digest("hex");
  const [last] = await q(
    "SELECT * FROM versions WHERE source_id=? AND section=? ORDER BY created_at DESC,id DESC LIMIT 1",
    [d.source_id, d.section],
  );
  if (
    last?.digest === digest &&
    (last.status === "pending" ||
      (last.status === "approved" && last.reviewed_at >= cutoff()))
  )
    return last;
  const key = id(),
    at = now();
  await q(
    "INSERT INTO versions(id,source_id,digest,section,body_en,body_bn,locator,publication_date,created_at) VALUES(?,?,?,?,?,?,?,?,?)",
    [
      key,
      d.source_id,
      digest,
      d.section,
      d.body_en,
      d.body_bn,
      d.locator,
      d.publication_date,
      at,
    ],
  );
  let ordinal = 0;
  for (const text of [...passages(d.body_en), ...passages(d.body_bn)])
    await q(
      "INSERT INTO document_chunks(id,version_id,ordinal,body) VALUES(?,?,?,?)",
      [id(), key, ordinal++, text],
    );
  await audit(q, "document", key, "imported", actor);
  return { id: key, status: "pending", digest };
}
export async function submitVideo(q: Query, body: unknown, actor: string) {
  const v = videoSchema.parse(body);
  await requireService(q, v.service);
  const key = id();
  await q(
    "INSERT INTO videos(id,service,youtube_id,title,channel,language,topic,classification,created_at) VALUES(?,?,?,?,?,?,?,?,?)",
    [key, ...Object.values(v), now()],
  );
  await audit(q, "video", key, "submitted", actor);
  return { id: key, status: "pending" };
}
export async function review(
  q: Query,
  entity: "document" | "video",
  key: string,
  action: "approved" | "rejected",
  actor: string,
  available: boolean,
) {
  const table = entity === "document" ? "versions" : "videos";
  const [row] = await q("SELECT * FROM " + table + " WHERE id=?", [key]);
  if (!row) throw new Problem(404, "Unknown submission");
  if (row.status !== "pending")
    throw new Problem(409, "This submission has already been reviewed");
  if (action === "approved") {
    if (entity === "document") {
      if (!(row.body_en.trim() && row.body_bn.trim()))
        throw new Problem(
          422,
          "Supply and review both language versions before publication",
        );
      const [newer] = await q(
        "SELECT id FROM versions WHERE source_id=? AND section=? AND created_at>? AND status IN ('approved','pending')",
        [row.source_id, row.section, row.created_at],
      );
      if (newer) throw new Problem(409, "A newer submission exists");
      await q(
        "UPDATE versions SET status='superseded' WHERE source_id=? AND section=? AND status='approved'",
        [row.source_id, row.section],
      );
    } else {
      if (!available)
        throw new Problem(422, "Confirm that the video plays on YouTube");
      await q(
        "UPDATE videos SET status='superseded' WHERE youtube_id=? AND service=? AND status='approved'",
        [row.youtube_id, row.service],
      );
      await q(
        "UPDATE videos SET availability='available',checked_at=? WHERE id=?",
        [now(), key],
      );
    }
  }
  await q("UPDATE " + table + " SET status=?,reviewed_at=? WHERE id=?", [
    action,
    now(),
    key,
  ]);
  await audit(q, entity, key, action, actor);
  return { id: key, status: action };
}
// Renews a published guide or video for another review window. It records that
// a person checked the source again; it never changes the published text.
export async function reconfirm(
  q: Query,
  entity: "document" | "video",
  key: string,
  actor: string,
  available: boolean,
) {
  const table = entity === "document" ? "versions" : "videos";
  const [row] = await q("SELECT * FROM " + table + " WHERE id=?", [key]);
  if (!row) throw new Problem(404, "Unknown submission");
  if (row.status !== "approved")
    throw new Problem(409, "Only a published item can be reconfirmed");
  const at = now();
  if (entity === "video") {
    if (!available)
      throw new Problem(422, "Confirm that the video plays on YouTube");
    await q(
      "UPDATE videos SET availability='available',checked_at=?,reviewed_at=? WHERE id=?",
      [at, at, key],
    );
  } else {
    await q("UPDATE versions SET reviewed_at=? WHERE id=?", [at, key]);
  }
  await audit(q, entity, key, "reconfirmed", actor);
  return { id: key, status: "approved", reviewed_at: at };
}
export async function workspace(q: Query) {
  const result: Record<string, Row[]> = {};
  for (const [name, sql] of Object.entries({
    services: "SELECT * FROM services ORDER BY en",
    sources: "SELECT s.*,COALESCE(opt.enabled,1) AS enabled FROM official_sources s LEFT JOIN source_options opt ON opt.source_id=s.id ORDER BY s.created_at DESC",
    documents: guideRows + " ORDER BY v.created_at DESC",
    videos: "SELECT * FROM videos ORDER BY created_at DESC",
    events: "SELECT * FROM review_events ORDER BY at DESC LIMIT 250",
    checks: "SELECT * FROM source_checks ORDER BY at DESC LIMIT 250",
  }))
    result[name] = await q(sql);
  return result;
}
