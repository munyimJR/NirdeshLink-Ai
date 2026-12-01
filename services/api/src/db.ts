import { randomUUID } from "node:crypto";
import { readFileSync, mkdirSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { dirname, resolve } from "node:path";
import { DatabaseSync } from "node:sqlite";
import pg from "pg";

export const root = fileURLToPath(new URL("../../../", import.meta.url));
export const now = () => new Date().toISOString();
export const id = randomUUID;
export type Row = Record<string, any>;
export type Query = (
  sql: string,
  params?: (string | number | null)[],
) => Promise<Row[]>;
export type Transaction = <T>(
  work: (query: Query) => Promise<T>,
  write?: boolean,
) => Promise<T>;

export async function openDatabase(
  path = process.env.SQLITE_PATH || resolve(root, "database/local.sqlite"),
  url = process.env.DATABASE_URL,
) {
  const schema = (name: string) =>
    readFileSync(resolve(root, "database/migrations", name), "utf8");
  let tx: Transaction;
  let close: () => Promise<void>;
  if (url) {
    const pool = new pg.Pool({ connectionString: url });
    await pool.query(schema("001_core.sql"));
    await pool.query(schema("002_postgres.sql"));
    await pool.query(schema("003_monitor.sql"));
    await pool.query("ALTER TABLE source_snapshots ENABLE ROW LEVEL SECURITY");
    await pool.query("ALTER TABLE source_options ENABLE ROW LEVEL SECURITY");
    tx = async (work, write = false) => {
      const client = await pool.connect();
      try {
        await client.query("BEGIN");
        if (write) await client.query("SELECT pg_advisory_xact_lock(744839)");
        const result = await work(async (sql, args = []) => {
          let index = 0;
          return (
            await client.query(
              sql.replace(/\?/g, () => "$" + ++index),
              args,
            )
          ).rows;
        });
        await client.query("COMMIT");
        return result;
      } catch (e) {
        await client.query("ROLLBACK");
        throw e;
      } finally {
        client.release();
      }
    };
    close = () => pool.end();
  } else {
    if (process.env.NODE_ENV === "production")
      throw Error("Set DATABASE_URL in production");
    mkdirSync(dirname(path), { recursive: true });
    const db = new DatabaseSync(path);
    db.exec("PRAGMA foreign_keys=ON; PRAGMA journal_mode=WAL;");
    db.exec(schema("001_core.sql"));
    db.exec(schema("003_monitor.sql"));
    let tail = Promise.resolve();
    tx = (work) => {
      const next = tail.then(async () => {
        db.exec("BEGIN");
        try {
          const result = await work(async (sql, args = []) =>
            db.prepare(sql).all(...args),
          );
          db.exec("COMMIT");
          return result;
        } catch (e) {
          db.exec("ROLLBACK");
          throw e;
        }
      });
      tail = next.then(
        () => {},
        () => {},
      );
      return next;
    };
    close = async () => {
      await tail;
      db.close();
    };
  }
  const catalogue = JSON.parse(
    readFileSync(resolve(root, "assets/catalogue.json"), "utf8"),
  ) as Row[];
  await tx(async (q) => {
    for (const s of catalogue)
      await q(
        "INSERT INTO services (slug,en,bn,category_en,category_bn,authority_en,authority_bn,portal,aliases) VALUES (?,?,?,?,?,?,?,?,?) ON CONFLICT(slug) DO NOTHING",
        [
          s.slug,
          s.en,
          s.bn,
          s.category_en,
          s.category_bn,
          s.authority_en,
          s.authority_bn,
          s.portal,
          s.aliases,
        ],
      );
  }, true);
  return { tx, close, postgres: !!url };
}
