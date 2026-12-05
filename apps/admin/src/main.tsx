import React, { useState } from "react";
import { createRoot } from "react-dom/client";
import {
  canEdit,
  canPublish,
  queue,
  latestChecks,
  needsAttention,
  published,
  describeTarget,
  expiring,
} from "./access.mjs";
import { RecordForm, type Workspace, type Row } from "./forms";
import "./style.css";

const base =
  (import.meta as unknown as { env: Record<string, string> }).env
    .VITE_API_BASE_URL || "http://127.0.0.1:4100";
const tabs = [
  "Overview",
  "Services",
  "Sources",
  "Documents",
  "Review queue",
  "Expiring soon",
  "Videos",
  "History",
] as const;
type Tab = (typeof tabs)[number];
function Brand() {
  return (
    <div className="brand">
      <span className="mark" aria-hidden="true">
        ↗
      </span>
      <b>
        Nirdesh<span>Link</span> <small>AI</small>
      </b>
    </div>
  );
}
function App() {
  const [key, setKey] = useState(""),
    [ws, setWs] = useState<Workspace | null>(null),
    [tab, setTab] = useState<Tab>("Overview"),
    [error, setError] = useState(""),
    [notice, setNotice] = useState(""),
    [draft, setDraft] = useState<Row | null>(null),
    [busy, setBusy] = useState(false),
    [chunks, setChunks] = useState<Row[]>([]),
    [selected, setSelected] = useState("");
  async function request(path: string, body?: Record<string, unknown>) {
    const res = await fetch(base + "/api/v1/admin/" + path, {
      method: body ? "POST" : "GET",
      headers: {
        Authorization: "Bearer " + key,
        ...(body ? { "Content-Type": "application/json" } : {}),
      },
      body: body ? JSON.stringify(body) : undefined,
      cache: "no-store",
    });
    const envelope = await res.json();
    if (!res.ok) throw Error(envelope.error || "Request failed");
    return envelope.data;
  }
  async function run(work: () => Promise<void>) {
    setBusy(true);
    setError("");
    setNotice("");
    try {
      await work();
    } catch (e) {
      setError(e instanceof Error ? e.message : "Cannot reach the API");
    } finally {
      setBusy(false);
    }
  }
  async function refresh() {
    setWs(await request("workspace"));
  }
  function navigate(t: Tab) {
    setTab(t);
    setDraft(null);
    setChunks([]);
    setSelected("");
    setNotice("");
    setError("");
  }
  if (!ws)
    return (
      <main className="login">
        <section>
          <Brand />
          <h1>Editorial sign-in</h1>
          <p>Manage service guides, official sources and the review queue.</p>
          <form
            onSubmit={(e) => {
              e.preventDefault();
              void run(refresh);
            }}
          >
            <label>
              Editorial access key
              <input
                type="password"
                autoComplete="off"
                value={key}
                onChange={(e) => setKey(e.target.value)}
                required
              />
            </label>
            <button disabled={busy}>
              {busy ? "Signing in…" : "Open workspace"}
            </button>
          </form>
          {error && <p role="alert">{error}</p>}
        </section>
      </main>
    );
  const pending = queue(ws) as Row[],
    kind = tab.toLowerCase();
  const formEnabled =
    (["services", "sources"].includes(kind) && ws.role === "admin") ||
    (["documents", "videos"].includes(kind) && canEdit(ws.role));
  const formOpen = draft !== null && formEnabled;
  const records =
    ws[kind as "services" | "sources" | "documents" | "videos"] ?? [];
  const select = (row: Row) => setDraft({ ...row });
  const review = (r: Row, action: string, available = false) =>
    run(async () => {
      await request("review", {
        id: r.id,
        entity: r.entity,
        action,
        available,
      });
      await refresh();
      setNotice("Decision recorded.");
    });
  const checks = latestChecks(ws.checks) as Map<string, Row>;
  const soon = expiring(ws) as Record<string, any>[];
  const reconfirm = (r: Record<string, any>) =>
    run(async () => {
      await request("reconfirm", {
        id: r.id,
        entity: r.entity,
        available: r.entity === "video",
      });
      await refresh();
      setNotice(
        "Reconfirmed. It stays public for another " +
          ws.window_days +
          " days.",
      );
    });
  return (
    <div className="layout">
      <aside>
        <Brand />
        <nav aria-label="Editorial navigation">
          {tabs.map((t) => (
            <button
              key={t}
              aria-current={tab === t ? "page" : undefined}
              onClick={() => navigate(t)}
            >
              {t}
              {t === "Review queue" && pending.length > 0 && (
                <b>{pending.length}</b>
              )}
              {t === "Expiring soon" && soon.length > 0 && (
                <b>{soon.length}</b>
              )}
            </button>
          ))}
        </nav>
        <footer>
          {ws.role}
          <button
            onClick={() => {
              setKey("");
              setWs(null);
              navigate("Overview");
            }}
          >
            Sign out
          </button>
        </footer>
      </aside>
      <main>
        <header>
          <div>
            <small>Editorial workspace</small>
            <h1>{tab}</h1>
          </div>
          <div>
            <button
              className="secondary"
              disabled={busy}
              onClick={() => void run(refresh)}
            >
              Refresh
            </button>
            {formEnabled && (
              <button onClick={() => setDraft(formOpen ? null : {})}>
                {formOpen
                  ? "Close form"
                  : "Add " +
                    ({
                      services: "service",
                      sources: "source",
                      documents: "document",
                      videos: "video",
                    }[kind] ?? "record")}
              </button>
            )}
          </div>
        </header>
        {error && <p role="alert">{error}</p>}
        {notice && <p role="status">{notice}</p>}
        {tab === "Overview" && (
          <>
            <div className="metrics">
              {[
                [pending.length, "Awaiting review", "Review queue"],
                [soon.length, "Expiring within 14 days", "Expiring soon"],
                [ws.sources.length, "Official sources", "Sources"],
                [
                  needsAttention(ws.checks).length,
                  "Sources needing attention",
                  "History",
                ],
              ].map(([n, label, t]) => (
                <button key={label} onClick={() => navigate(t as Tab)}>
                  <strong>{n}</strong>
                  {label}
                </button>
              ))}
            </div>
            <h2>Latest activity</h2>
            <History rows={ws.events.slice(0, 8)} workspace={ws} />
          </>
        )}
        {formOpen && (
          <article>
            <h2>
              {draft?.id || draft?.slug ? "Edit submission" : "New record"}
            </h2>
            <RecordForm
              key={kind + (draft?.id ?? draft?.slug ?? "new")}
              kind={kind}
              workspace={ws}
              initial={draft ?? undefined}
              submit={async (body) => {
                await run(async () => {
                  await request(kind, body);
                  await refresh();
                  setDraft(null);
                  setNotice("Record saved.");
                });
              }}
            />
          </article>
        )}
        {["Services", "Sources", "Documents", "Videos"].includes(tab) && (
          <section>
            {records.length === 0 && <p>No records yet.</p>}
            {records.map((row) => (
              <article key={row.id || row.slug}>
                <div className="row">
                  <div>
                    <small>{row.status ?? row.category_en ?? row.kind}</small>
                    <h2>{row.en || row.title}</h2>
                    <p>
                      {[
                        row.bn || row.service,
                        row.section || row.authority || row.channel,
                        row.locator,
                      ]
                        .filter(Boolean)
                        .join(" · ")}
                    </p>
                  </div>
                  {formEnabled && kind !== "sources" && (
                    <button className="secondary" onClick={() => select(row)}>
                      {kind === "services" ? "Edit" : "Create revision"}
                    </button>
                  )}
                </div>
                {kind === "sources" && (
                  <>
                    <a href={row.url} target="_blank" rel="noreferrer">
                      {row.url}
                    </a>
                    <p>
                      Latest check ·{" "}
                        {checks.get(row.id)?.outcome ?? "Awaiting first check"}
                      </p>
                      {ws.role==="admin"&&<form onSubmit={e=>{e.preventDefault();const fields=new FormData(e.currentTarget);void run(async()=>{await request("sources/"+row.id+"/settings",{kind:fields.get("kind"),enabled:fields.get("enabled")==="on"});await refresh();setNotice("Source settings saved.");});}}>
                        <label>Retrieval method<select name="kind" defaultValue={row.kind}>{["html","pdf","api","manual"].map(k=><option key={k}>{k}</option>)}</select></label>
                        <label className="check"><input type="checkbox" name="enabled" defaultChecked={Boolean(row.enabled)}/>Enable monitoring and public guidance from this source</label>
                        <button className="secondary" disabled={busy}>Save settings</button>
                      </form>}
                  </>
                )}
                {kind === "documents" && (
                  <details>
                    <summary>Inspect text and passages</summary>
                    <p className="body">{row.body_en}</p>
                    <p className="body" lang="bn">
                      {row.body_bn}
                    </p>
                    <button
                      className="secondary"
                      onClick={() =>
                        void run(async () => {
                          setChunks(
                            await request("documents/" + row.id + "/chunks"),
                          );
                          setSelected(row.id);
                        })
                      }
                    >
                      Inspect chunks
                    </button>
                    {selected === row.id &&
                      chunks.map((v) => (
                        <p className="body" key={v.id}>
                          {v.ordinal} · {v.body}
                        </p>
                      ))}
                  </details>
                )}
                {kind === "videos" && (
                  <a
                    href={"https://www.youtube.com/watch?v=" + row.youtube_id}
                    target="_blank"
                    rel="noreferrer"
                  >
                    Open on YouTube
                  </a>
                )}
              </article>
            ))}
          </section>
        )}
        {tab === "Review queue" &&
          (pending.length === 0 ? (
            <article>No submissions await review.</article>
          ) : (
            pending.map((r) => (
              <article key={r.id}>
                <small>
                  {r.entity} · {r.service} · {r.section || r.topic}
                </small>
                <h2>{r.title}</h2>
                <a
                  href={
                    r.url || "https://www.youtube.com/watch?v=" + r.youtube_id
                  }
                  target="_blank"
                  rel="noreferrer"
                >
                  Inspect original source ↗
                </a>
                {r.body_en && <p className="body">{r.body_en}</p>}
                {r.body_bn && (
                  <p className="body" lang="bn">
                    {r.body_bn}
                  </p>
                )}
                {r.entity === "document" && (
                  <Current row={published(ws, r) as Row | undefined} />
                )}
                {canPublish(ws.role) && (
                  <form
                    onSubmit={(e) => {
                      e.preventDefault();
                      void review(r, "approved", r.entity === "video");
                    }}
                  >
                    {r.entity === "video" && (
                      <label className="check">
                        <input type="checkbox" required />I checked playback,
                        channel classification and relevance.
                      </label>
                    )}
                    <div className="row">
                      <button disabled={busy}>Approve publication</button>
                      <button
                        type="button"
                        className="secondary"
                        disabled={busy}
                        onClick={() => void review(r, "rejected")}
                      >
                        Reject
                      </button>
                    </div>
                  </form>
                )}
              </article>
            ))
          ))}
        {tab === "Expiring soon" &&
          (soon.length === 0 ? (
            <article>
              Nothing expires within 14 days. Guides and videos stay public for{" "}
              {ws.window_days} days after their last review.
            </article>
          ) : (
            soon.map((r) => (
              <article key={r.entity + r.id}>
                <small>
                  {r.entity} · {r.service} · {r.section || r.topic}
                </small>
                <h2>{r.title}</h2>
                <p>
                  {r.expired
                    ? "Expired " +
                      new Date(r.expires_at).toLocaleDateString() +
                      " · hidden from the app until reconfirmed or replaced"
                    : "Expires " +
                      new Date(r.expires_at).toLocaleDateString() +
                      " · " +
                      r.days_left +
                      " days left"}
                </p>
                <a
                  href={
                    r.url || "https://www.youtube.com/watch?v=" + r.youtube_id
                  }
                  target="_blank"
                  rel="noreferrer"
                >
                  Inspect original source ↗
                </a>
                {canPublish(ws.role) && (
                  <form
                    onSubmit={(e) => {
                      e.preventDefault();
                      void reconfirm(r);
                    }}
                  >
                    <label className="check">
                      <input type="checkbox" required />
                      {r.entity === "video"
                        ? "I checked that the video still plays and is still relevant."
                        : "I checked that the official source still says this."}
                    </label>
                    <button disabled={busy}>Reconfirm</button>
                  </form>
                )}
              </article>
            ))
          ))}
        {tab === "History" && (
          <>
            <h2>Editorial decisions</h2>
            <History rows={ws.events} workspace={ws} />
            <h2>Source checks</h2>
            {ws.checks.length === 0 ? (
              <p>No checks recorded yet.</p>
            ) : (
              ws.checks.map((r) => (
                <article key={r.id}>
                  {ws.sources.find((s) => s.id === r.source_id)?.title} ·{" "}
                  {r.outcome} · {r.at}
                </article>
              ))
            )}
          </>
        )}
      </main>
    </div>
  );
}
function Current({ row }: { row?: Row }) {
  return row ? (
    <details>
      <summary>Compare with the published version this would replace</summary>
      <p className="body">{row.body_en}</p>
      <p className="body" lang="bn">
        {row.body_bn}
      </p>
    </details>
  ) : (
    <p>No published version exists for this section yet.</p>
  );
}
function History({ rows, workspace }: { rows: Row[]; workspace: Workspace }) {
  return rows.length === 0 ? (
    <article>No activity yet.</article>
  ) : (
    <article>
      {rows.map((r) => (
        <div className="event" key={r.id}>
          <strong>
            {r.entity} · {r.action}
          </strong>
          <span>{describeTarget(workspace, r)}</span>
          <span>
            {r.actor} · {new Date(r.at).toLocaleString()}
          </span>
        </div>
      ))}
    </article>
  );
}
createRoot(document.getElementById("root")!).render(
  <React.StrictMode>
    <App />
  </React.StrictMode>,
);
