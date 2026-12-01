import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import { openDatabase, root } from "./db.js";
import { createApp } from "./app.js";
import { importVersion, registerSource, submitVideo } from "./content.js";

const db = await openDatabase();
if (process.argv.includes("--stage-passport")) {
  const seed = JSON.parse(
    readFileSync(resolve(root, "database/seed/passport.json"), "utf8"),
  );
  const video = JSON.parse(
    readFileSync(resolve(root, "database/seed/passport-video.json"), "utf8"),
  );
  await db.tx(async (q) => {
    const source = await registerSource(q, seed.source, "bootstrap");
    await importVersion(
      q,
      { ...seed.document, source_id: source.id },
      "bootstrap",
    );
    if (
      !(
        await q("SELECT id FROM videos WHERE youtube_id=? AND service=?", [
          video.youtube_id,
          video.service,
        ])
      ).length
    )
      await submitVideo(q, video, "bootstrap");
  }, true);
  console.log("E-Passport entry staged for editorial review.");
  await db.close();
} else {
  if (
    process.env.NODE_ENV === "production" &&
    (!process.env.INTERNAL_KEY ||
      process.env.INTERNAL_KEY.length < 32 ||
      !process.env.CORS_ORIGINS)
  )
    throw Error("Configure internal authentication and browser origins");
  const app = createApp(db.tx, db.postgres);
  const port = Number(process.env.PORT ?? 4100);
  const server = app.listen(port, process.env.BIND_ADDRESS ?? "127.0.0.1", () =>
    console.log("NirdeshLink API listening on port " + port),
  );
  for (const signal of ["SIGTERM", "SIGINT"])
    process.once(signal, () =>
      server.close(() => {
        void db.close();
      }),
    );
}
