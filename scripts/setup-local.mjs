import { readFileSync, writeFileSync, existsSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { randomBytes } from "node:crypto";
const root = new URL("../", import.meta.url);
const template = readFileSync(new URL(".env.example", root), "utf8");
const local = template.replace(
  /^(ADMIN_KEY|EDITOR_KEY|REVIEWER_KEY|INTERNAL_KEY)=$/gm,
  (_, name) => name + "=" + randomBytes(32).toString("hex"),
);
const voiceDir = new URL("build/whisper-tiny/", root);
const speechReady =
  existsSync(new URL("model.bin", voiceDir)) &&
  (existsSync(new URL(".venv/Lib/site-packages/faster_whisper", root)) ||
    process.env.ENABLE_LOCAL_SPEECH === "1");
const config = speechReady
  ? local
      .replace(
        /^WHISPER_MODEL_DIR=$/m,
        "WHISPER_MODEL_DIR=" + fileURLToPath(voiceDir).split("\\").join("/"),
      )
      .replace(/^TTS_BACKEND=$/m, "TTS_BACKEND=espeak")
  : local;
try {
  writeFileSync(new URL(".env", root), config, { flag: "wx", mode: 0o600 });
  console.log(
    "Local credentials created in .env. Use ADMIN_KEY to sign in to the local editorial console.",
  );
} catch (e) {
  if (e.code !== "EEXIST") throw e;
  console.log("Using the existing .env file.");
}
