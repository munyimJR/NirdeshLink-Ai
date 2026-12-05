import { z } from "zod";
export class Problem extends Error {
  constructor(
    public status: number,
    message: string,
  ) {
    super(message);
  }
}
const short = z.string().trim().min(1).max(256);
export const slug = z.string().regex(/^[a-z][a-z0-9-]{0,63}$/);
export const officialUrl = z
  .url()
  .max(2048)
  .refine((value) => {
    const u = new URL(value);
    return (
      u.protocol === "https:" &&
      u.hostname.endsWith(".gov.bd") &&
      !u.username &&
      !u.password &&
      !u.port
    );
  }, "Use an HTTPS Bangladesh government domain");
export const serviceSchema = z.object({
  slug,
  en: short,
  bn: short,
  category_en: short,
  category_bn: short,
  authority_en: short,
  authority_bn: short,
  portal: officialUrl,
  aliases: short,
});
export const sourceSchema = z.object({
  service: slug,
  title: short,
  authority: short,
  url: officialUrl,
  kind: z.enum(["html", "pdf", "api", "manual"]),
});
export const documentSchema = z
  .object({
    source_id: z.uuid(),
    section: z.enum([
      "overview",
      "steps",
      "documents",
      "fees",
      "eligibility",
      "collection",
      "faq",
    ]),
    body_en: z.string().trim().max(60000),
    body_bn: z.string().trim().max(60000),
    locator: z.string().max(256).default(""),
    publication_date: z.union([z.iso.date(), z.literal("")]).default(""),
  })
  .refine((x) => !!(x.body_en || x.body_bn), "Provide source text");
export const videoSchema = z.object({
  service: slug,
  youtube_id: z.string().regex(/^[\w-]{11}$/),
  title: short,
  channel: short,
  language: z.enum(["bn", "en", "mixed"]),
  topic: short,
  classification: z.enum(["official", "independent"]),
});
export const chatSchema = z.object({
  question: z.string().trim().min(1).max(2000),
  language: z.enum(["en", "bn"]),
  service: slug.nullable().optional(),
  history: z
    .array(
      z.object({
        role: z.enum(["user", "assistant"]),
        text: z.string().max(2500),
      }),
    )
    .max(8)
    .default([]),
});
export const reconfirmSchema = z.object({
  entity: z.enum(["document", "video"]),
  id: z.uuid(),
  available: z.boolean().default(false),
});
export const pageSchema = z.object({
  limit: z.coerce.number().int().min(1).max(100).default(50),
  offset: z.coerce.number().int().min(0).default(0),
  q: z.string().max(200).default(""),
});
