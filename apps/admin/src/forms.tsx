import { useState, type FormEvent } from "react";
export type Row = Record<string, string>;
export type Workspace = {
  services: Row[];
  sources: Row[];
  documents: Row[];
  videos: Row[];
  events: Row[];
  checks: Row[];
  role: string;
  window_days: number;
};
export type Send = (
  path: string,
  body?: Record<string, unknown>,
) => Promise<any>;
type Field = {
  key: string;
  label: string;
  choices?: [string, string][];
  long?: boolean;
  optional?: boolean;
};
export function RecordForm({
  kind,
  workspace,
  initial,
  submit,
}: {
  kind: string;
  workspace: Workspace;
  initial?: Row;
  submit: (body: Row) => Promise<void>;
}) {
  const [busy, setBusy] = useState(false);
  const select = (key: string, label: string, items: string[]): Field => ({
    key,
    label,
    choices: items.map((v) => [v, v]),
  });
  const short = (key: string, label: string): Field => ({ key, label });
  const service: Field = {
    key: "service",
    label: "Service",
    choices: workspace.services.map((v) => [v.slug, v.en]),
  };
  const fields: Record<string, Field[]> = {
    services: [
      short("slug", "URL slug"),
      short("en", "English name"),
      short("bn", "Bangla name"),
      short("category_en", "Category in English"),
      short("category_bn", "Category in Bangla"),
      short("authority_en", "Authority in English"),
      short("authority_bn", "Authority in Bangla"),
      short("portal", "Official HTTPS portal"),
      short("aliases", "Search aliases"),
    ],
    sources: [
      service,
      short("title", "Source title"),
      short("authority", "Publishing authority"),
      short("url", "Official HTTPS URL"),
      select("kind", "Retrieval method", ["html", "pdf", "api", "manual"]),
    ],
    documents: [
      {
        key: "source_id",
        label: "Registered source",
        choices: workspace.sources.map((v) => [v.id, v.title]),
      },
      select("section", "Guide section", [
        "overview",
        "steps",
        "documents",
        "fees",
        "eligibility",
        "collection",
        "faq",
      ]),
      { ...short("locator", "Page or section heading"), optional: true },
      { ...short("publication_date", "Publication date"), optional: true },
      {
        key: "body_en",
        label: "English source text or reviewed translation",
        long: true,
        optional: true,
      },
      {
        key: "body_bn",
        label: "Bangla source text or reviewed translation",
        long: true,
        optional: true,
      },
    ],
    videos: [
      service,
      short("youtube_id", "YouTube video ID"),
      short("title", "Video title"),
      short("channel", "Channel name"),
      short("topic", "Topic"),
      select("language", "Language", ["bn", "en", "mixed"]),
      select("classification", "Channel classification", [
        "official",
        "independent",
      ]),
    ],
  };
  async function save(e: FormEvent<HTMLFormElement>) {
    e.preventDefault();
    const form = e.currentTarget;
    setBusy(true);
    try {
      await submit(Object.fromEntries(new FormData(form)) as Row);
    } finally {
      setBusy(false);
    }
  }
  return (
    <form onSubmit={save} className="record-form">
      {fields[kind].map((f) => (
        <label key={f.key}>
          {f.label}
          {f.choices ? (
            <select name={f.key} defaultValue={initial?.[f.key] ?? ""} required>
              <option value="" disabled>
                Select…
              </option>
              {f.choices.map(([id, title]) => (
                <option key={id} value={id}>
                  {title}
                </option>
              ))}
            </select>
          ) : f.long ? (
            <textarea
              rows={5}
              name={f.key}
              defaultValue={initial?.[f.key]}
              required={!f.optional}
            />
          ) : (
            <input
              name={f.key}
              defaultValue={initial?.[f.key]}
              required={!f.optional}
              type={
                f.key === "publication_date"
                  ? "date"
                  : f.key === "url" || f.key === "portal"
                    ? "url"
                    : "text"
              }
            />
          )}
        </label>
      ))}
      <button disabled={busy}>
        {busy
          ? "Saving…"
          : kind === "documents" || kind === "videos"
            ? "Submit for review"
            : "Save record"}
      </button>
    </form>
  );
}
