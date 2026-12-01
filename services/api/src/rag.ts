import type { Row, Transaction } from "./db.js";
import { active, cutoff } from "./content.js";
import { chatSchema, Problem } from "./validation.js";
import { redact } from "./redact.js";
export async function aiCall(
  path: string,
  body: unknown,
  binary = false,
): Promise<any> {
  const url = process.env.AI_URL ?? "http://127.0.0.1:8000";
  try {
    const r = await fetch(url + path, {
      method: "POST",
      redirect: "error",
      headers: {
        "Content-Type": "application/json",
        Authorization: "Bearer " + (process.env.INTERNAL_KEY ?? ""),
      },
      body: JSON.stringify(body),
      signal: AbortSignal.timeout(52000),
    });
    if (!r.ok) throw Error();
    return binary ? Buffer.from(await r.arrayBuffer()) : await r.json();
  } catch {
    throw new Problem(503, "Processing service unavailable");
  }
}
export function terms(text: string) {
  return [
    ...new Set(
      text
        .normalize("NFKC")
        .toLowerCase()
        .split(/[^\p{L}\p{M}\p{N}]+/u)
        .filter(
          (t) =>
            t.length > 1 &&
            ![
              "the",
              "for",
              "and",
              "how",
              "do",
              "my",
              "to",
              "is",
              "can",
              "what",
              "আমি",
              "কী",
              "কি",
              "করব",
            ].includes(t),
        ),
    ),
  ];
}
// Common words as written in English, Banglish and Bangla. Keyword retrieval
// uses them to match a question against a passage in another script.
const glossary = [
  ["passport", "pasport", "পাসপোর্ট"],
  ["application", "apply", "abedon", "আবেদন"],
  ["start", "shuru", "শুরু"],
  ["district", "jela", "জেলা"],
  ["police", "thana", "থানা"],
  ["address", "thikana", "ঠিকানা"],
  ["correct", "correction", "songshodhon", "shongshodhon", "vul", "সংশোধন", "ভুল"],
  ["document", "documents", "kagoj", "কাগজ", "দলিল"],
  ["register", "registration", "nibondhon", "নিবন্ধন", "রেজিস্ট্র"],
  ["licence", "license", "লাইসেন্স"],
  ["mutation", "namjari", "মিউটেশন", "নামজারি"],
  ["father", "baba", "পিতা", "বাবা"],
  ["name", "নাম"],
  ["return", "রিটার্ন"],
  ["fee", "fees", "ফি"],
  ["time", "days", "সময়", "কার্যদিবস"],
  ["new", "notun", "নতুন"],
];
export function expand(words: string[]) {
  return [
    ...new Set(
      words.flatMap((word) => [
        word,
        // Bangla case endings: নামের and নাম refer to the same thing.
        word.replace(/(?<=.{3})(ের|এর|তে|টি|টা|র|ে)$/u, ""),
        ...(glossary.find((g) => g.some((w) => word.startsWith(w))) ?? []),
      ]),
    ),
  ];
}
// Questions often name the kind of section they need without using its words.
const intents: [RegExp, string][] = [
  [/\b(start|apply|how do i|how to|shuru|abedon)\b|শুরু|আবেদন কর|কীভাবে|কিভাবে/iu, "steps"],
  [/\b(documents?|papers|kagoj)\b|কাগজ|দলিল/iu, "documents"],
  [/\b(how long|time|days|koto din)\b|কত দিন|কতদিন|সময়/iu, "collection"],
  [/\b(fees?|costs?)\b|ফি|খরচ/iu, "fees"],
  [/\bwhat is\b|কী এই|কি এই/iu, "overview"],
];
export const wantedSection = (question: string) =>
  intents.find(([pattern]) => pattern.test(question))?.[1];
export const abstain = (bn: boolean) =>
  bn
    ? "এই প্রশ্নের উত্তর দেওয়ার মতো পর্যালোচিত সরকারি তথ্য পাওয়া যায়নি। সংশ্লিষ্ট সরকারি পোর্টাল দেখুন।"
    : "There is insufficient reviewed evidence to answer this question. Please check the responsible department’s official portal.";
export async function answer(
  tx: Transaction,
  body: unknown,
  postgres: boolean,
) {
  const parsed = chatSchema.parse(body),
    input = {
      ...parsed,
      question: redact(parsed.question),
      history: parsed.history.map((m) => ({ ...m, text: redact(m.text) })),
    },
    bn = input.language === "bn",
    query = terms(input.question);
  const catalogue = await tx((q) => q("SELECT * FROM services"));
  const matches = catalogue
    .map((s) => ({
      s,
      score: query.filter((t) =>
        terms([s.slug, s.en, s.bn, s.aliases].join(" ")).includes(t),
      ).length,
    }))
    .sort((a, b) => b.score - a.score);
  const inferred =
    matches[0]?.score > 0 && matches[0].score > (matches[1]?.score ?? 0)
      ? matches[0].s.slug
      : null;
  const service =
    input.service ||
    inferred ||
    input.history
      .slice()
      .reverse()
      .filter((m) => m.role === "user")
      .map(
        (m) =>
          catalogue.find((s) =>
            terms(m.text).some((t) =>
              terms(s.aliases + " " + s.slug).includes(t),
            ),
          )?.slug,
      )
      .find(Boolean);
  if (!service)
    return {
      text: bn
        ? "কোন সেবা বা নথি নিয়ে আপনার প্রশ্ন?"
        : "Which service or document do you need help with?",
      sources: [],
      status: "clarify",
    };
  if (!catalogue.some((s) => s.slug === service))
    throw new Problem(404, "Unknown service");
  const fallback = {
    text: abstain(bn),
    sources: [],
    service,
    status: "insufficient",
  };
  let vector: number[] | undefined;
  const model = process.env.EMBEDDING_MODEL;
  if (postgres && model) {
    const response = await aiCall("/embed", { texts: [input.question] });
    vector = response.vectors[0];
  }
  const base =
    "SELECT c.id,c.body,v.id AS version_id,v.section,v.locator,v.reviewed_at,v.publication_date,s.title,s.url,s.authority,s.service FROM document_chunks c JOIN versions v ON v.id=c.version_id JOIN official_sources s ON s.id=v.source_id WHERE " +
    active +
    " AND s.service=?";
  const rows = await tx(async (q) => {
    if (postgres && vector && model) {
      const minSimilarity = Number(process.env.MIN_VECTOR_SIMILARITY || 0.8);
      const semantic = await q(
        base +
          " AND c.embedding_model=? AND c.embedding IS NOT NULL AND (c.embedding <=> CAST(? AS vector))<=? ORDER BY c.embedding <=> CAST(? AS vector) LIMIT 16",
        [
          cutoff(),
          service,
          model,
          JSON.stringify(vector),
          1 - minSimilarity,
          JSON.stringify(vector),
        ],
      );
      const lexical = await q(
        base +
          " AND to_tsvector('simple',c.body) @@ plainto_tsquery('simple',?) LIMIT 16",
        [cutoff(), service, input.question],
      );
      return [
        ...new Map([...semantic, ...lexical].map((r) => [r.id, r])).values(),
      ];
    }
    return q(base + " ORDER BY v.reviewed_at DESC,c.ordinal LIMIT 400", [
      cutoff(),
      service,
    ]);
  });
  const section = wantedSection(input.question);
  const rank = (wanted: string[]) =>
    rows
      .map((r) => {
        const words = wanted.filter((t) =>
          r.body.toLowerCase().includes(t),
        ).length;
        return { r, score: words + (r.section === section ? 3 : 0) };
      })
      .sort((a, b) => b.score - a.score);
  let ranked = rank(expand(query));
  // A short follow-up ("and then?") shares no words with the passage it is
  // about, so fall back to the words of the previous question.
  if (!vector && !ranked.some((x) => x.score > 0)) {
    const previous = input.history.filter((m) => m.role === "user").at(-1);
    if (previous) ranked = rank(expand(terms(previous.text)));
  }
  // The model only sees a few passages, so offer those in the answer language.
  const inLanguage = ranked.filter(
    (x) => /[\u0980-\u09ff]/.test(x.r.body) === bn,
  );
  const evidence = (inLanguage.length ? inLanguage : ranked)
    .filter((x) => x.score > 0 || vector)
    .slice(0, 6)
    .map((x) => ({ ...x.r, body: x.r.body.slice(0, 6500) }));
  if (!evidence.length) return fallback;
  const result = await aiCall("/chat", { ...input, service, evidence });
  const ids: unknown[] = Array.isArray(result.citations)
    ? result.citations
    : [];
  if (
    typeof result.text !== "string" ||
    !result.text.trim() ||
    /https?:\/\//i.test(result.text) ||
    !["answer", "clarify", "insufficient"].includes(result.status)
  )
    return fallback;
  if (result.status !== "answer")
    return result.status === "insufficient"
      ? fallback
      : { text: result.text, sources: [], status: "clarify", service };
  if (!ids.length || ids.some((k) => !evidence.some((r: Row) => r.id === k)))
    return fallback;
  const sources = [...new Set(ids)]
    .map((key) => evidence.find((r: Row) => r.id === key)!)
    .map((r: Row) => ({
      id: r.id,
      title: r.title,
      authority: r.authority,
      url: r.url,
      locator: r.locator,
      version_id: r.version_id,
      reviewed_at: r.reviewed_at,
      publication_date: r.publication_date,
    }));
  return {
    text: result.text,
    sources,
    service,
    status: "answer",
    mode: result.mode,
  };
}
