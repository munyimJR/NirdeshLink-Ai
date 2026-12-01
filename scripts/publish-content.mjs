// Imports the collected official content into the local database.
// Without --approve everything waits in the review queue. Use --approve only
// after the project owner has agreed to publish it; each decision is audited
// and can be reversed from the editorial console.
import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import { openDatabase, root } from "../services/api/dist/db.js";
import {
  registerSource,
  importVersion,
  submitVideo,
  review,
} from "../services/api/dist/content.js";

const approve = process.argv.includes("--approve");
if (approve && process.env.DATABASE_URL)
  throw Error("--approve is limited to the local development database");
const read = (name) =>
  JSON.parse(readFileSync(resolve(root, "database/seed", name), "utf8"));
const pack = read("content.json");
const passport = read("passport.json");
const sources = [
  { ...passport.source, documents: [passport.document] },
  ...pack.sources,
];
const videos = [read("passport-video.json"), ...pack.videos];
const actor = "content pack (owner approved)";
const db = await openDatabase();
const counts = { published: 0, pending: 0, unchanged: 0 };
await db.tx(async (q) => {
  async function decide(entity, row) {
    if (row.status !== "pending") counts.unchanged++;
    else if (!approve) counts.pending++;
    else {
      await review(q, entity, row.id, "approved", actor, entity === "video");
      counts.published++;
    }
  }
  for (const { documents, ...source } of sources) {
    const saved = await registerSource(q, source, "content pack");
    for (const document of documents) {
      const version = await importVersion(
        q,
        { ...document, source_id: saved.id },
        "content pack",
      );
      await decide("document", version);
    }
  }
  for (const video of videos) {
    const [existing] = await q(
      "SELECT * FROM videos WHERE youtube_id=? AND service=? ORDER BY created_at DESC LIMIT 1",
      [video.youtube_id, video.service],
    );
    await decide(
      "video",
      existing ?? (await submitVideo(q, video, "content pack")),
    );
  }
}, true);
await db.close();
console.log(JSON.stringify(counts));
