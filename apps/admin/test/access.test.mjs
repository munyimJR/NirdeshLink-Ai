import assert from "node:assert/strict";
import test from "node:test";
import { canEdit, canPublish, queue } from "../src/access.mjs";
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
