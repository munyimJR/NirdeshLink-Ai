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
const DAY = 86400000;
// Published guides and videos that have lapsed or will within `soonDays`.
// Guides count from their last review; videos from their last playback check,
// because that is what the public API filters on.
export function expiring(workspace, now = Date.now(), soonDays = 14) {
  const days = workspace.window_days;
  if (!Number.isFinite(days)) return [];
  return [
    ...workspace.documents.map((row) => ({
      ...row,
      entity: "document",
      since: row.reviewed_at,
    })),
    ...workspace.videos.map((row) => ({
      ...row,
      entity: "video",
      since: row.checked_at ?? row.reviewed_at,
    })),
  ]
    .filter((row) => row.status === "approved")
    .map((row) => {
      const start = Date.parse(row.since);
      const ends = Number.isNaN(start) ? now : start + days * DAY;
      return {
        ...row,
        expires_at: new Date(ends).toISOString(),
        expired: ends <= now,
        days_left: Math.max(0, Math.ceil((ends - now) / DAY)),
      };
    })
    .filter((row) => Date.parse(row.expires_at) - now <= soonDays * DAY)
    .sort((a, b) => a.expires_at.localeCompare(b.expires_at));
}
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
