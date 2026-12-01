// Scores complete answers (gateway retrieval + AI service) over the benchmark.
// Uses a disposable in-memory database. Pass --model to use the local GGUF model.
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
const useModel = process.argv.includes("--model");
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
  PROVIDER_BASE_URL: useModel ? "http://127.0.0.1:18747/v1" : "",
  PROVIDER_API_KEY: "",
  LLM_MODEL: useModel ? "nirdesh-local" : "",
  LLM_ANSWER_MODE: useModel ? "extractive" : "",
  AI_URL: "http://127.0.0.1:18748",
  EMBEDDING_MODEL: "",
  NODE_ENV: "test",
});
const children = [];
async function ready(url, options = {}, expected = 200) {
  for (let i = 0; i < 200; i++) {
    try {
      if ((await fetch(url, options)).status === expected) return;
    } catch {}
    await new Promise((r) => setTimeout(r, 250));
  }
  throw Error("Readiness timeout " + url);
}
const db = await openDatabase(":memory:", "");
try {
  if (useModel) {
    children.push(
      spawn(
        process.env.LLAMA_SERVER ||
          resolve(root, "build/local-model/runtime/llama-server.exe"),
        [
          "--model",
          process.env.LLAMA_MODEL ||
            resolve(
              root,
              "build/local-model/qwen2.5-1.5b-instruct-q4_k_m.gguf",
            ),
          ..."--alias nirdesh-local --host 127.0.0.1 --port 18747 --threads 4 --ctx-size 4096 --parallel 1 --log-disable".split(
            " ",
          ),
        ],
        { windowsHide: true, stdio: "ignore" },
      ),
    );
    await ready("http://127.0.0.1:18747/health");
  }
  children.push(
    spawn(
      python,
      "-m uvicorn nirdesh.app:app --port 18748 --no-access-log".split(" "),
      { cwd: resolve(root, "services/ai"), windowsHide: true, stdio: "ignore" },
    ),
  );
  await ready(process.env.AI_URL + "/chat", { method: "POST" }, 401);
  const seed = JSON.parse(
    readFileSync(resolve(root, "database/seed/passport.json"), "utf8"),
  );
  await db.tx(async (q) => {
    const source = await registerSource(q, seed.source, "evaluation");
    const version = await importVersion(
      q,
      { ...seed.document, source_id: source.id },
      "evaluation",
    );
    await review(q, "document", version.id, "approved", "evaluation", false);
  }, true);
  const questions = readFileSync(
    resolve(root, "evaluation/questions.jsonl"),
    "utf8",
  )
    .trim()
    .split("\n")
    .map((line) => JSON.parse(line));
  const totals = {};
  const times = [];
  for (const item of questions) {
    const start = Date.now();
    const result = await answer(
      db.tx,
      {
        question: item.question,
        language: item.language === "en" ? "en" : "bn",
        service: item.service,
      },
      false,
    );
    times.push(Date.now() - start);
    const row = (totals[item.language] ??= {
      questions: 0,
      expectedStatus: 0,
      answerable: 0,
      answeredWithCorrectCitation: 0,
      unsupportedAnswered: 0,
    });
    row.questions++;
    if (process.argv.includes("--verbose") && result.status !== item.expected_status)
      console.log(item.id, item.expected_status, "->", result.status, item.question);
    if (result.status === item.expected_status) row.expectedStatus++;
    if (item.expected_status === "answer") {
      row.answerable++;
      if (
        result.status === "answer" &&
        result.sources.every((s) => s.url === seed.source.url)
      )
        row.answeredWithCorrectCitation++;
    } else if (result.status === "answer") row.unsupportedAnswered++;
  }
  times.sort((a, b) => a - b);
  console.table(totals);
  console.log(
    JSON.stringify({
      mode: useModel ? "local model, extractive" : "development adapter",
      medianMs: times[Math.floor(times.length / 2)],
      p95Ms: times[Math.floor(times.length * 0.95)],
    }),
  );
} finally {
  for (const child of children.reverse()) child.kill();
  await db.close();
}
