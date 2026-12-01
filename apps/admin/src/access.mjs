export const canEdit = (role) => role === "admin" || role === "editor";
export const canPublish = (role) => role === "admin" || role === "reviewer";
export function queue(workspace) {
  return [
    ...workspace.documents.map((row) => ({ ...row, entity: "document" })),
    ...workspace.videos.map((row) => ({ ...row, entity: "video" })),
  ]
    .filter((row) => row.status === "pending")
    .sort((a, b) => b.created_at.localeCompare(a.created_at));
}
export function latestChecks(checks) {
  const latest = new Map();
  // The workspace lists checks newest first.
  for (const check of checks)
    if (!latest.has(check.source_id)) latest.set(check.source_id, check);
  return latest;
}
export const needsAttention = (checks) =>
  [...latestChecks(checks).values()].filter((check) =>
    ["failed", "blocked", "manual_required"].includes(check.outcome),
  );
export const published = (workspace, row) =>
  workspace.documents.find(
    (d) =>
      d.status === "approved" &&
      d.source_id === row.source_id &&
      d.section === row.section,
  );
export function describeTarget(workspace, event) {
  const rows = {
    document: workspace.documents,
    video: workspace.videos,
    source: workspace.sources,
  }[event.entity];
  const row = rows?.find((r) => r.id === event.target);
  if (!row) return event.target;
  return [row.title, row.section, row.status && "now " + row.status]
    .filter(Boolean)
    .join(" · ");
}
