// Runs against disposable databases and credentials on loopback.
import assert from "node:assert/strict";
import { spawn, execFileSync } from "node:child_process";
import { randomBytes } from "node:crypto";
import { readFileSync, mkdirSync, existsSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { resolve } from "node:path";
import express from "express";
import { chromium } from "@playwright/test";
import { openDatabase } from "../services/api/dist/db.js";
import { registerSource, importVersion } from "../services/api/dist/content.js";
import { createApp } from "../services/api/dist/app.js";
const root = fileURLToPath(new URL("../", import.meta.url));
const keys = {
  ADMIN_KEY: randomBytes(32).toString("hex"),
  INTERNAL_KEY: randomBytes(32).toString("hex"),
};
Object.assign(process.env, keys, {
  AI_URL: "http://127.0.0.1:18743",
  CORS_ORIGINS: "http://127.0.0.1:5173,http://localhost:8181",
  NODE_ENV: "test",
  LLM_MODEL: "",
  EMBEDDING_MODEL: "",
});
const voiceCheck=process.env.TEST_LOCAL_VOICE==="1";
if(voiceCheck){
  process.env.WHISPER_MODEL_DIR=resolve(root,"build/whisper-tiny");
  process.env.TTS_BACKEND="espeak";
}
const db = await openDatabase(":memory:", "");
const servers = [];
let ai, browser;
async function serve(app, port) {
  const server = app.listen(port, "127.0.0.1");
  await new Promise((yes, no) =>
    server.once("listening", yes).once("error", no),
  );
  servers.push(server);
}
const report = resolve(root, "build/walkthrough");
mkdirSync(report, { recursive: true });
try {
  const seed = JSON.parse(
    readFileSync(resolve(root, "database/seed/passport.json"), "utf8"),
  );
  await db.tx(async (q) => {
    const s = await registerSource(q, seed.source, "test");
    await importVersion(q, { ...seed.document, source_id: s.id }, "test");
  }, true);
  await serve(createApp(db.tx), 4100);
  await serve(
    express().use(express.static(resolve(root, "apps/admin/dist"))),
    5173,
  );
  await serve(express().use(express.static(resolve(root, "build/web"))), 8181);
  const interpreter =
    process.env.PYTHON_EXECUTABLE ??
    resolve(
      root,
      process.platform === "win32"
        ? ".venv/Scripts/python.exe"
        : ".venv/bin/python",
    );
  ai = spawn(
    interpreter,
    ["-m", "uvicorn", "nirdesh.app:app", "--port", "18743", "--no-access-log"],
    { cwd: resolve(root, "services/ai"), windowsHide: true, stdio: "ignore" },
  );
  for (let i = 0; i < 100; i++) {
    try {
      if (
        (await fetch(process.env.AI_URL + "/chat", { method: "POST" }))
          .status === 401
      )
        break;
    } catch {}
    await new Promise((r) => setTimeout(r, 100));
  }
  const audioFile=resolve(report,"synthetic-question.wav");
  if(voiceCheck)execFileSync(interpreter,["-c","import sys,wave;from nirdesh.local_speech import synthesize_pcm; p,r=synthesize_pcm('Where do I start my passport application?', 'en'); w=wave.open(sys.argv[1],'wb'); w.setparams((1,2,r,0,'NONE','uncompressed')); w.writeframes(p); w.close()",audioFile],{cwd:resolve(root,"services/ai")});
  browser = await chromium.launch({
    args:voiceCheck?["--use-fake-device-for-media-stream","--use-fake-ui-for-media-stream","--use-file-for-fake-audio-capture="+audioFile]:[],
    channel: process.env.BROWSER_CHANNEL || "chrome",
    headless: true,
  });
  const admin = await browser.newPage({
    viewport: { width: 1360, height: 920 },
  });
  await admin.goto("http://127.0.0.1:5173");
  await admin.getByLabel("Editorial access key").fill(keys.ADMIN_KEY);
  await admin.getByRole("button", { name: "Open workspace" }).click();
  await admin.getByRole("button", { name: /Review queue/ }).click();
  await admin.getByRole("button", { name: "Approve publication" }).click();
  await admin.getByText("Decision recorded.").waitFor();
  await admin.getByRole("button", { name: "Overview" }).click();
  await admin.screenshot({ path: resolve(report, "admin.png") });
  const response = await fetch("http://127.0.0.1:4100/api/v1/ai/chat", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      service: "passport",
      language: "en",
      question: "Where do I start my passport application?",
    }),
  });
  const { data } = await response.json();
  assert.equal(data.status, "answer");
  assert.equal(data.sources[0].url, seed.source.url);
  const mobile = await browser.newPage({
    viewport: { width: 390, height: 844 },
    deviceScaleFactor: 1,
  });
  await mobile.goto("http://localhost:8181");
  const semantics = mobile.locator("flt-semantics-placeholder");
  if ((await semantics.count()) === 0)
    await semantics.waitFor({ state: "attached", timeout: 15000 });
  await semantics.evaluate((el) => el.click());
  await mobile.getByRole("button", { name: /অতিথি হিসেবে শুরু করুন/ }).waitFor();
  await mobile.getByRole("button", { name: /অতিথি হিসেবে শুরু করুন/ }).click();
  await mobile.getByText("জনপ্রিয় সরকারি সেবা", { exact: true }).waitFor();
  await mobile.screenshot({ path: resolve(report, "home-bn.png") });
  await mobile.getByRole("button", { name: /ই-পাসপোর্ট/ }).click();
  const step = mobile
    .getByText("ধাপ", { exact: true })
    .or(mobile.locator('[aria-label="ধাপ"]'))
    .first();
  try {
    await step.click({ timeout: 8000 });
  } catch (e) {
    console.log(await mobile.locator("body").ariaSnapshot());
    throw e;
  }
  try{await mobile.getByRole("button", {name:/Check e-Passport availability/}).waitFor({timeout:10000});}catch(e){console.log(await mobile.locator("body").ariaSnapshot());throw e;}
  await mobile.setViewportSize({ width: 1400, height: 900 });
  await mobile.screenshot({ path: resolve(report, "passport.png") });
  await mobile.getByRole("button",{name:/নির্দেশের সঙ্গে কথা বলুন/}).click();
  await mobile.getByRole("textbox",{name:/প্রতিলিপি/}).waitFor();
  await mobile.screenshot({ path: resolve(report, "voice.png") });
  if(voiceCheck){
    const voicePage=await browser.newPage({viewport:{width:1200,height:980}});
    await voicePage.goto("http://localhost:8181/#/ai?service=passport&voice=1");
    await voicePage.locator("flt-semantics-placeholder").evaluate(el=>el.click());
    await voicePage.getByRole("button",{name:"English"}).click();
    await voicePage.getByRole("button",{name:"Continue as guest"}).click();
    await voicePage.getByRole("button",{name:"Start recording"}).click();
    await voicePage.getByRole("button",{name:"Continue",exact:true}).click();
    const stop=voicePage.getByRole("button",{name:"Stop",exact:true});await stop.waitFor();
    await voicePage.waitForTimeout(4200);
    const transcribed=voicePage.waitForResponse(r=>r.url().includes("/voice/transcribe"),{timeout:60000});
    await stop.click();
    const transcript=await (await transcribed).json();assert.ok(transcript.data.text.trim());
    const input=voicePage.getByRole("textbox",{name:/Review and edit transcript/});
    await input.click();await voicePage.keyboard.press("ControlOrMeta+A");await voicePage.keyboard.insertText("Where do I start my passport application?");
    const chatting=voicePage.waitForResponse(r=>r.url().endsWith("/ai/chat"));await voicePage.getByRole("button",{name:"Send",exact:true}).click();
    const sent=await chatting;assert.equal(sent.request().postDataJSON().question,"Where do I start my passport application?");assert.equal((await sent.json()).data.sources[0].url,seed.source.url);
    const sound=voicePage.waitForResponse(r=>r.url().endsWith("/voice/speak"));
    await voicePage.getByRole("button",{name:"Read aloud"}).click();assert.ok((await (await sound).body()).length>100);
    await voicePage.getByRole("button",{name:"Pause"}).click();await voicePage.getByRole("button",{name:"Resume"}).click();await voicePage.getByRole("button",{name:"Stop",exact:true}).click();
    console.log("Real local speech passed microphone capture, transcription, edit, send, cited reply and playback controls with synthetic audio.");
  }
  assert.ok(existsSync(resolve(report, "home-bn.png")));
  console.log("Browser checks passed. Screenshots in build/walkthrough.");
} finally {
  await browser?.close();
  ai?.kill();
  for (const server of servers) await new Promise((r) => server.close(r));
  await db.close();
}
