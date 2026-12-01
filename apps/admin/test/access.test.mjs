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
