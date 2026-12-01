import assert from "node:assert/strict";
import { randomBytes } from "node:crypto";
import { spawn } from "node:child_process";
import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { openDatabase } from "../services/api/dist/db.js";
import {
  registerSource,
  importVersion,
  review,
} from "../services/api/dist/content.js";
import { answer } from "../services/api/dist/rag.js";

const root = fileURLToPath(new URL("../", import.meta.url));
const server =
  process.env.LLAMA_SERVER ||
  resolve(root, "build/local-model/runtime/llama-server.exe");
const model =
  process.env.LLAMA_MODEL ||
  resolve(root, "build/local-model/qwen2.5-1.5b-instruct-q4_k_m.gguf");
const python =
  process.env.PYTHON_EXECUTABLE ||
  resolve(
    root,
    process.platform === "win32"
      ? ".venv/Scripts/python.exe"
      : ".venv/bin/python",
  );
Object.assign(process.env, {
  INTERNAL_KEY: randomBytes(32).toString("hex"),
  PROVIDER_BASE_URL: "http://127.0.0.1:18745/v1",
  LLM_MODEL: "nirdesh-local",
  LLM_ANSWER_MODE: "extractive",
  AI_URL: "http://127.0.0.1:18746",
  EMBEDDING_MODEL: "",
  NODE_ENV: "test",
  PROVIDER_API_KEY: "",
});
const children = [];
const db = await openDatabase(":memory:", "");
async function ready(url, options = {}, expected = 200) {
  for (let i = 0; i < 200; i++) {
    try {
      if ((await fetch(url, options)).status === expected) return;
    } catch {}
    await new Promise((r) => setTimeout(r, 250));
  }
  throw Error("Readiness timeout " + url);
}
try {
  children.push(
    spawn(
      server,
      [
        "--model",
        model,
        "--alias",
        "nirdesh-local",
        "--port",
        "18745",
        "--host",
        "127.0.0.1",
        "--threads",
        "4",
        "--ctx-size",
        "4096",
        "--parallel",
        "1",
        "--log-disable",
      ],
      { windowsHide: true, stdio: "ignore" },
    ),
  );
  await ready("http://127.0.0.1:18745/health");
  children.push(
    spawn(
      python,
      [
        "-m",
        "uvicorn",
        "nirdesh.app:app",
        "--port",
        "18746",
        "--no-access-log",
      ],
      { cwd: resolve(root, "services/ai"), windowsHide: true, stdio: "ignore" },
    ),
  );
  await ready(process.env.AI_URL + "/chat", { method: "POST" }, 401);
  const seed = JSON.parse(
    readFileSync(resolve(root, "database/seed/passport.json"), "utf8"),
  );
  await db.tx(async (q) => {
    const s = await registerSource(q, seed.source, "test");
    const v = await importVersion(
      q,
      { ...seed.document, source_id: s.id },
      "test",
    );
    await review(q, "document", v.id, "approved", "test reviewer", false);
  }, true);
  let history = [];
  for (const [language, question, expected] of [
    ["en", "Where do I start my passport application?", "answer"],
    ["en", "Which police station do I select?", "answer"],
    ["bn", "পাসপোর্টের আবেদন কোথা থেকে শুরু করব?", "answer"],
    ["en", "passport abedon kothay shuru korbo?", "answer"],
    ["en", "What is the passport renewal fee?", "insufficient"],
    ["bn", "পাসপোর্ট পেতে কত দিন লাগে?", "insufficient"],
  ]) {
    const start = Date.now();
    const data = await answer(
      db.tx,
      {
        language,
        service: "passport",
        question,
        history: question.startsWith("Which") ? history : [],
      },
      false,
    );
    assert.ok(data.sources.every((s) => s.url === seed.source.url));
    if (data.status === "answer") assert.ok(data.sources.length);
    console.log(
      JSON.stringify({
        question,
        expected,
        status: data.status,
        mode: data.mode ?? null,
        text: data.text,
        citations: data.sources.length,
        ms: Date.now() - start,
      }),
    );
    if (history.length === 0)
      history = [
        { role: "user", text: question },
        { role: "assistant", text: data.text },
      ];
  }
} finally {
  for (const child of children.reverse()) child.kill();
  await db.close();
}
