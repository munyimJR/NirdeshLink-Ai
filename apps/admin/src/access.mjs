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
