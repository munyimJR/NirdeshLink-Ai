import assert from "node:assert/strict";
import test from "node:test";
import { canEdit, canPublish, expiring, queue } from "../src/access.mjs";
test("editors submit and reviewers publish", () => {
  assert.ok(canEdit("editor"));
  assert.ok(!canPublish("editor"));
  assert.ok(canPublish("reviewer"));
  assert.ok(!canEdit("reviewer"));
});
test("review queue excludes published records", () => {
  const list = queue({
    documents: [
      { status: "approved" },
      { status: "pending", created_at: "2026-01" },
    ],
    videos: [{ status: "pending", created_at: "2026-02" }],
  });
  assert.deepEqual(
    list.map((x) => x.entity),
    ["video", "document"],
  );
});

test("only the latest check of each source counts as needing attention", async () => {
  const { needsAttention, published } = await import("../src/access.mjs");
  const checks = [
    { source_id: "a", outcome: "checked" },
    { source_id: "a", outcome: "failed" },
    { source_id: "b", outcome: "blocked" },
  ];
  assert.deepEqual(
    needsAttention(checks).map((c) => c.source_id),
    ["b"],
  );
  const documents = [
    { id: "1", source_id: "a", section: "fees", status: "superseded" },
    { id: "2", source_id: "a", section: "fees", status: "approved" },
  ];
  assert.equal(
    published({ documents }, { source_id: "a", section: "fees" }).id,
    "2",
  );
});

test("lists published items that have lapsed or lapse within two weeks", () => {
  const now = Date.parse("2026-06-01T00:00:00Z");
  const ago = (days) => new Date(now - days * 86400000).toISOString();
  const workspace = {
    window_days: 90,
    documents: [
      { id: "old", status: "approved", reviewed_at: ago(100) },
      { id: "soon", status: "approved", reviewed_at: ago(80) },
      { id: "fresh", status: "approved", reviewed_at: ago(10) },
      { id: "replaced", status: "superseded", reviewed_at: ago(200) },
      { id: "waiting", status: "pending", reviewed_at: null },
    ],
    videos: [
      // A video is judged by its last playback check, not its approval date.
      {
        id: "clip",
        status: "approved",
        reviewed_at: ago(5),
        checked_at: ago(95),
      },
      { id: "checked", status: "approved", reviewed_at: ago(95), checked_at: ago(1) },
    ],
  };
  const list = expiring(workspace, now);
  assert.deepEqual(
    list.map((r) => r.id),
    ["old", "clip", "soon"],
  );
  assert.deepEqual(
    list.map((r) => r.expired),
    [true, true, false],
  );
  assert.equal(list[2].days_left, 10);
  assert.equal(list[2].entity, "document");
  assert.deepEqual(expiring(workspace, now, 30).length, 3);
  // Without a window from the server nothing can be judged.
  assert.deepEqual(expiring({ ...workspace, window_days: undefined }, now), []);
});
