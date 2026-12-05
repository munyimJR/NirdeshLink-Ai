import test from "node:test";
import assert from "node:assert/strict";
import { randomBytes } from "node:crypto";
import type { AddressInfo } from "node:net";
import { openDatabase } from "../src/db.js";
import { createApp, publicRateLimit } from "../src/app.js";
import { contract } from "../src/contract.js";
import { redact } from "../src/redact.js";
import { expand, terms } from "../src/rag.js";
import { reviewWindowDays } from "../src/content.js";
import { trustProxy } from "../src/security.js";

test("public discovery and the complete editorial lifecycle", async (t) => {
  const keys = Object.fromEntries(
    ["admin", "editor", "reviewer", "internal"].map((r) => [
      r,
      randomBytes(32).toString("hex"),
    ]),
  );
  for (const [r, key] of Object.entries(keys))
    process.env[r.toUpperCase() + "_KEY"] = key;
  const db = await openDatabase(":memory:", "");
  const server = createApp(db.tx).listen(0, "127.0.0.1");
  await new Promise<void>((resolve) => server.once("listening", resolve));
  t.after(async () => {
    await new Promise<void>((r) => server.close(() => r()));
    await db.close();
  });
  const origin = "http://127.0.0.1:" + (server.address() as AddressInfo).port;
  const call = async (path: string, role?: string, body?: unknown) => {
    const res = await fetch(origin + path, {
      method: body === undefined ? "GET" : "POST",
      headers: {
        ...(role ? { Authorization: "Bearer " + keys[role] } : {}),
        "Content-Type": "application/json",
      },
      body: body === undefined ? undefined : JSON.stringify(body),
    });
    return { status: res.status, ...(await res.json()) };
  };
  const api = "/api/v1/",
    admin = api + "admin/";
  assert.equal((await call(api + "services")).data.length, 6);
  assert.equal((await call(api + "search?q=jonmo")).data[0].slug, "birth");
  assert.equal((await call(api + "services?limit=200")).status, 422);
  assert.equal((await call(admin + "workspace")).status, 401);
  assert.equal((await call("/internal/jobs")).status, 401);
  assert.equal(
    (
      await fetch(origin + api + "services", {
        headers: { Origin: "https://untrusted.example" },
      })
    ).status,
    403,
  );
  const source = {
    service: "passport",
    title: "Test source",
    authority: "Test authority",
    url: "https://epassport.gov.bd/onboarding",
    kind: "html",
  };
  assert.equal((await call(admin + "sources", "editor", source)).status, 403);
  const sid = (await call(admin + "sources", "admin", source)).data.id;
  assert.equal(
    (
      await call(admin + "sources", "admin", {
        ...source,
        url: "http://127.0.0.1/",
      })
    ).status,
    422,
  );
  const draft = {
    source_id: sid,
    body_en: "Sample reviewed text for tests.",
    body_bn: "পরীক্ষার জন্য পর্যালোচিত লেখা।",
    section: "steps",
  };
  const one = (await call(admin + "documents", "editor", draft)).data.id;
  assert.equal((await call(admin + "documents", "editor", draft)).data.id, one);
  const guides = api + "services/passport/guides";
  assert.deepEqual((await call(guides)).data, []);
  const decision = (id: string, action = "approved") => ({
    entity: "document",
    id,
    action,
  });
  assert.equal(
    (await call(admin + "review", "editor", decision(one))).status,
    403,
  );
  assert.equal(
    (await call(admin + "review", "reviewer", decision(one))).status,
    200,
  );
  const two = (
    await call(admin + "documents", "editor", {
      ...draft,
      body_en: "New reviewed test text.",
    })
  ).data.id;
  assert.equal((await call(guides)).data[0].id, one);
  const settings=admin+"sources/"+sid+"/settings";
  assert.equal((await call(settings,"editor",{kind:"manual",enabled:false})).status,403);
  assert.equal((await call(settings,"admin",{kind:"manual",enabled:false})).status,200);
  assert.deepEqual((await call(guides)).data,[]);
  assert.equal((await call(settings,"admin",{kind:"html",enabled:true})).status,200);
  assert.equal((await call(guides)).data[0].id, one);
  const outcomes = await Promise.all([
    call(admin + "review", "reviewer", decision(two)),
    call(admin + "review", "reviewer", decision(two)),
  ]);
  assert.deepEqual(outcomes.map((o) => o.status).sort(), [200, 409]);
  assert.deepEqual(
    (await call(guides)).data.map((r: any) => r.id),
    [two],
  );
  const snapshot = {
    source_id: sid,
    digest: "b".repeat(64),
    body_en: "Changed source text",
    body_bn: "",
  };
  assert.equal(
    (await call("/internal/snapshot", "internal", snapshot)).data.changed,
    true,
  );
  assert.equal(
    (await call("/internal/snapshot", "internal", snapshot)).data.changed,
    false,
  );
  assert.deepEqual(
    (await call(guides)).data.map((r: any) => r.id),
    [two],
  );
  const pending = (
    await call(admin + "workspace", "editor")
  ).data.documents.find((r: any) => r.status === "pending");
  assert.equal(
    (await call(admin + "review", "reviewer", decision(pending.id))).status,
    422,
  );
  assert.equal(
    (await call(admin + "review", "reviewer", decision(pending.id, "rejected")))
      .status,
    200,
  );
  const video = {
    service: "passport",
    youtube_id: "TESTvideo01",
    title: "Test",
    channel: "Test",
    topic: "test",
    classification: "independent",
    language: "bn",
  };
  const vid = (await call(admin + "videos", "editor", video)).data.id;
  assert.equal((await call(api + "videos")).data.length, 0);
  assert.equal(
    (
      await call(admin + "review", "reviewer", {
        entity: "video",
        id: vid,
        action: "approved",
        available: true,
      })
    ).status,
    200,
  );
  assert.equal((await call(api + "services/passport/videos")).data.length, 1);
  await call("/internal/video", "internal", {
    id: vid,
    availability: "unavailable",
  });
  assert.equal((await call(api + "videos")).data.length, 0);
  await db.tx(
    (q) => q("UPDATE versions SET reviewed_at='2000-01-01' WHERE id=?", [two]),
    true,
  );
  assert.deepEqual((await call(guides)).data, []);
  assert.equal(
    (
      await call(api + "ai/chat", undefined, {
        question: "passport",
        language: "en",
        service: "passport",
      })
    ).data.status,
    "insufficient",
  );
  assert.equal(
    (
      await call(api + "ai/chat", undefined, {
        question: "help",
        language: "en",
      })
    ).data.status,
    "clarify",
  );
  assert.equal(
    (await call(api + "ai/voice/transcribe?language=bn", undefined, {})).status,
    422,
  );
  assert.equal(
    (
      await call(api + "ai/voice/speak", undefined, {
        text: "",
        language: "en",
      })
    ).status,
    422,
  );
  for (let i = 0; i < 24; i++)
    await call(api + "ai/chat", undefined, {
      question: "help",
      language: "en",
    });
  assert.equal((await call(api + "ai/chat", undefined, {})).status, 429);
  assert.equal((await call("/openapi.json")).openapi, "3.1.0");
});
test("public operations are documented", () => {
  const c = contract();
  assert.ok(
    c.paths["/ai/voice/transcribe"].post.requestBody.content[
      "application/octet-stream"
    ],
  );
  assert.ok(c.paths["/admin/review"].post.security);
  assert.ok(c.paths["/admin/reconfirm"].post.security);
});
test("the review window is configurable and validated", () => {
  const saved = process.env.REVIEW_WINDOW_DAYS;
  try {
    delete process.env.REVIEW_WINDOW_DAYS;
    assert.equal(reviewWindowDays(), 90);
    process.env.REVIEW_WINDOW_DAYS = "30";
    assert.equal(reviewWindowDays(), 30);
    for (const bad of ["0", "-5", "abc", "1.5", "400"]) {
      process.env.REVIEW_WINDOW_DAYS = bad;
      assert.throws(() => reviewWindowDays(), /REVIEW_WINDOW_DAYS/, bad);
    }
  } finally {
    if (saved === undefined) delete process.env.REVIEW_WINDOW_DAYS;
    else process.env.REVIEW_WINDOW_DAYS = saved;
  }
});
test("published guides and videos can be reconfirmed before they expire", async (t) => {
  const keys = Object.fromEntries(
    ["admin", "editor", "reviewer"].map((r) => [
      r,
      randomBytes(32).toString("hex"),
    ]),
  );
  for (const [r, key] of Object.entries(keys))
    process.env[r.toUpperCase() + "_KEY"] = key;
  const db = await openDatabase(":memory:", "");
  const server = createApp(db.tx).listen(0, "127.0.0.1");
  await new Promise<void>((resolve) => server.once("listening", resolve));
  t.after(async () => {
    delete process.env.REVIEW_WINDOW_DAYS;
    await new Promise<void>((r) => server.close(() => r()));
    await db.close();
  });
  const origin = "http://127.0.0.1:" + (server.address() as AddressInfo).port;
  const call = async (path: string, role?: string, body?: unknown) => {
    const res = await fetch(origin + path, {
      method: body === undefined ? "GET" : "POST",
      headers: {
        ...(role ? { Authorization: "Bearer " + keys[role] } : {}),
        "Content-Type": "application/json",
      },
      body: body === undefined ? undefined : JSON.stringify(body),
    });
    return { status: res.status, ...(await res.json()) };
  };
  const api = "/api/v1/",
    admin = api + "admin/";
  const source = (
    await call(admin + "sources", "admin", {
      service: "passport",
      title: "Test source",
      authority: "Test authority",
      url: "https://epassport.gov.bd/onboarding",
      kind: "html",
    })
  ).data.id;
  const document = {
    source_id: source,
    body_en: "Sample reviewed text for tests.",
    body_bn: "পরীক্ষার জন্য পর্যালোচিত লেখা।",
    section: "steps",
  };
  const guides = api + "services/passport/guides";
  const reconfirm = (body: unknown, role = "reviewer") =>
    call(admin + "reconfirm", role, body);
  const doc = (await call(admin + "documents", "editor", document)).data.id;
  // A pending submission is not published, so it cannot be renewed.
  assert.equal((await reconfirm({ entity: "document", id: doc })).status, 409);
  await call(admin + "review", "reviewer", {
    entity: "document",
    id: doc,
    action: "approved",
  });
  assert.equal((await call(guides)).data.length, 1);
  const workspace = (await call(admin + "workspace", "editor")).data;
  assert.equal(workspace.window_days, 90);
  // Ten days old is public under the default window, hidden under a week.
  await db.tx(
    (q) =>
      q("UPDATE versions SET reviewed_at=? WHERE id=?", [
        new Date(Date.now() - 10 * 86400000).toISOString(),
        doc,
      ]),
    true,
  );
  assert.equal((await call(guides)).data.length, 1);
  process.env.REVIEW_WINDOW_DAYS = "7";
  assert.equal((await call(admin + "workspace", "editor")).data.window_days, 7);
  assert.deepEqual((await call(guides)).data, []);
  // Only publishers may renew, and only a published record.
  assert.equal(
    (await reconfirm({ entity: "document", id: doc }, "editor")).status,
    403,
  );
  assert.equal(
    (
      await reconfirm({
        entity: "document",
        id: "00000000-0000-4000-8000-000000000000",
      })
    ).status,
    404,
  );
  const renewed = await reconfirm({ entity: "document", id: doc });
  assert.equal(renewed.status, 200);
  assert.equal((await call(guides)).data.length, 1);
  assert.equal((await call(guides)).data[0].body_en, document.body_en);
  const events = (await call(admin + "workspace", "editor")).data.events;
  assert.ok(
    events.some((e: any) => e.target === doc && e.action === "reconfirmed"),
  );
  // A superseded version cannot be renewed.
  const next = (
    await call(admin + "documents", "editor", {
      ...document,
      body_en: "Newer reviewed test text.",
    })
  ).data.id;
  await call(admin + "review", "reviewer", {
    entity: "document",
    id: next,
    action: "approved",
  });
  assert.equal((await reconfirm({ entity: "document", id: doc })).status, 409);
  // Videos are visible only while their playback check is recent.
  delete process.env.REVIEW_WINDOW_DAYS;
  const video = (
    await call(admin + "videos", "editor", {
      service: "passport",
      youtube_id: "TESTvideo01",
      title: "Test",
      channel: "Test",
      topic: "test",
      classification: "independent",
      language: "bn",
    })
  ).data.id;
  await call(admin + "review", "reviewer", {
    entity: "video",
    id: video,
    action: "approved",
    available: true,
  });
  assert.equal((await call(api + "videos")).data.length, 1);
  await db.tx(
    (q) =>
      q("UPDATE videos SET checked_at='2000-01-01' WHERE id=?", [video]),
    true,
  );
  assert.equal((await call(api + "videos")).data.length, 0);
  assert.equal((await reconfirm({ entity: "video", id: video })).status, 422);
  assert.equal(
    (await reconfirm({ entity: "video", id: video, available: true })).status,
    200,
  );
  assert.equal((await call(api + "videos")).data.length, 1);
});
test("sensitive numbers and codes are redacted from questions", () => {
  for (const [input, secret] of [
    ["My NID is 1990123456789 and it is wrong", "1990123456789"],
    ["আমার নম্বর ১৯৯০১২৩৪৫৬", "১৯৯০"],
    ["call 01712-345678", "345678"],
    ["my OTP is 482913", "482913"],
    ["otp 4821", "4821"],
    ["password: hunter22", "hunter22"],
  ])
    assert.ok(!redact(input).includes(secret), input);
  for (const text of [
    "How do I reset my password?",
    "Passport fee for 48 pages in 2026",
    "ই-পাসপোর্টের ফি কত?",
  ])
    assert.equal(redact(text), text);
});
test("Banglish words also match Bangla and English passages", () => {
  const words = expand(terms("passport abedon kothay shuru korbo?"));
  for (const word of ["পাসপোর্ট", "আবেদন", "application", "start"])
    assert.ok(words.includes(word), word);
});
test("the proxy setting accepts a count or addresses but never true", () => {
  const saved = process.env.TRUST_PROXY;
  try {
    delete process.env.TRUST_PROXY;
    assert.equal(trustProxy(), false);
    assert.equal(trustProxy(""), false);
    assert.equal(trustProxy("false"), false);
    assert.equal(trustProxy("1"), 1);
    assert.equal(trustProxy(" 2 "), 2);
    assert.equal(trustProxy("loopback, 10.0.0.0/8"), "loopback, 10.0.0.0/8");
    assert.throws(() => trustProxy("true"), /TRUST_PROXY/);
  } finally {
    if (saved !== undefined) process.env.TRUST_PROXY = saved;
  }
});
async function serve(setting?: string) {
  if (setting === undefined) delete process.env.TRUST_PROXY;
  else process.env.TRUST_PROXY = setting;
  const db = await openDatabase(":memory:", "");
  const server = createApp(db.tx).listen(0, "127.0.0.1");
  await new Promise<void>((resolve) => server.once("listening", resolve));
  return {
    origin: "http://127.0.0.1:" + (server.address() as AddressInfo).port,
    async close() {
      await new Promise<void>((r) => server.close(() => r()));
      await db.close();
    },
  };
}
test("clients behind a trusted proxy get their own rate limit", async (t) => {
  const saved = process.env.TRUST_PROXY;
  t.after(() => {
    if (saved === undefined) delete process.env.TRUST_PROXY;
    else process.env.TRUST_PROXY = saved;
  });
  const attempt = async (setting?: string) => {
    const app = await serve(setting);
    const ask = (client: string) =>
      fetch(app.origin + "/api/v1/ai/chat", {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "X-Forwarded-For": client,
        },
        body: "{}",
      }).then((r) => r.status);
    try {
      // Assistant requests are limited to 24 a minute per client. An empty
      // body is refused with 422 but still counts toward the limit.
      for (let i = 0; i < 24; i++) await ask("203.0.113.1");
      return [await ask("203.0.113.1"), await ask("203.0.113.2")];
    } finally {
      await app.close();
    }
  };
  // Header ignored: every guest behind the proxy shares one allowance.
  assert.deepEqual(await attempt(), [429, 429]);
  // One trusted proxy: each forwarded address is counted on its own.
  assert.deepEqual(await attempt("1"), [429, 422]);
});
test("every public route shares an overall rate limit", async (t) => {
  const saved = process.env.TRUST_PROXY;
  t.after(() => {
    if (saved === undefined) delete process.env.TRUST_PROXY;
    else process.env.TRUST_PROXY = saved;
  });
  const app = await serve();
  t.after(() => app.close());
  const get = (path: string) =>
    fetch(app.origin + path).then(async (r) => {
      await r.arrayBuffer();
      return r.status;
    });
  for (let i = 0; i < publicRateLimit; i++)
    assert.equal(await get("/api/v1/capabilities"), 200);
  // The catalogue, guide, video and update reads had no limit before.
  for (const path of [
    "/api/v1/services",
    "/api/v1/services/passport/guides",
    "/api/v1/videos",
    "/api/v1/updates",
  ])
    assert.equal(await get(path), 429, path);
  // Health checks sit outside the public API.
  assert.equal(await get("/health"), 200);
});
