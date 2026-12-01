import test from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import { PGlite } from "@electric-sql/pglite";
import { vector } from "@electric-sql/pglite-pgvector";
import { root } from "../src/db.js";
test("PostgreSQL migrations, row security and vector distance", async () => {
  const db = new PGlite({ extensions: { vector } });
  try {
    for (const name of ["001_core.sql", "002_postgres.sql", "003_monitor.sql"])
      await db.exec(
        readFileSync(resolve(root, "database/migrations", name), "utf8"),
      );
    const result = await db.query(
      "SELECT '[1,0]'::vector <=> '[1,0]'::vector AS distance",
    );
    assert.equal((result.rows[0] as any).distance, 0);
    const rls = await db.query(
      "SELECT relrowsecurity FROM pg_class WHERE relname='versions'",
    );
    assert.equal((rls.rows[0] as any).relrowsecurity, true);
  } finally {
    await db.close();
  }
});
