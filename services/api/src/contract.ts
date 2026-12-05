import { z } from "zod";
import {
  serviceSchema,
  sourceSchema,
  videoSchema,
  chatSchema,
  documentSchema,
  reconfirmSchema,
} from "./validation.js";
export function contract() {
  const string = { type: "string" },
    paths: Record<string, any> = {};
  const schemas: Record<string, any> = {
    SourceSettings:{type:'object',required:['kind','enabled'],properties:{kind:{enum:['html','pdf','api','manual']},enabled:{type:'boolean'}}},
    Service: z.toJSONSchema(serviceSchema),
    Source: z.toJSONSchema(sourceSchema),
    Video: z.toJSONSchema(videoSchema),
    Question: z.toJSONSchema(chatSchema),
    Document: z.toJSONSchema(documentSchema),
    Reconfirm: z.toJSONSchema(reconfirmSchema),
  };
  const json = (schema: unknown) => ({ "application/json": { schema } });
  for (const [method, path, summary, model] of [
    ["post","/admin/sources/{id}/settings","Update source retrieval and visibility","SourceSettings"],
    ["get", "/capabilities", "Read configured speech availability"],
    ["get", "/services", "Browse service categories"],
    ["get", "/search", "Search Bangla, English and Banglish aliases"],
    ["get", "/services/{slug}", "Get a service"],
    ["get", "/services/{slug}/guides", "Read reviewed guide sections"],
    ["get", "/services/{slug}/videos", "Browse service tutorials"],
    ["get", "/videos", "Browse reviewed available tutorials"],
    ["get", "/updates", "Find recently reviewed sections"],
    ["get", "/sources/{id}", "Open a public source"],
    [
      "post",
      "/ai/chat",
      "Get guidance with server-resolved sources",
      "Question",
    ],
    [
      "post",
      "/ai/voice/transcribe",
      "Transcribe 16 kHz mono signed 16-bit little-endian PCM",
    ],
    ["post", "/ai/voice/speak", "Synthesize audio for a written answer"],
    ["get", "/admin/workspace", "Read editorial workspace"],
    ["post", "/admin/services", "Save a catalogue entry", "Service"],
    ["post", "/admin/sources", "Register an official source", "Source"],
    ["post", "/admin/documents", "Import a pending version", "Document"],
    ["get", "/admin/documents/{id}/chunks", "Inspect extracted passages"],
    ["post", "/admin/videos", "Submit a tutorial", "Video"],
    ["post", "/admin/review", "Approve or reject a submission"],
    [
      "post",
      "/admin/reconfirm",
      "Renew a published guide or video before it expires",
      "Reconfirm",
    ],
  ]) {
    const params: any[] = [...path.matchAll(/\{(\w+)\}/g)].map((m) => ({
      in: "path",
      name: m[1],
      required: true,
      schema: string,
    }));
    if (
      [
        "/services",
        "/search",
        "/videos",
        "/updates",
        "/services/{slug}/videos",
      ].includes(path)
    )
      for (const n of ["limit", "offset"])
        params.push({ in: "query", name: n, schema: { type: "integer" } });
    if (path === "/search" || path === "/services")
      params.push({ in: "query", name: "q", schema: string });
    if (path.endsWith("transcribe"))
      params.push({
        in: "query",
        name: "language",
        required: true,
        schema: { enum: ["bn", "en"] },
      });
    const op: any = {
      summary,
      parameters: params,
      responses: {
        "200": {
          description: "Success",
          content: path.endsWith("/speak")
            ? { "audio/mpeg": { schema: { type: "string", format: "binary" } } }
            : json({
                type: "object",
                required: ["data", "requestId"],
                properties: {
                  data: {},
                  requestId: string,
                  meta: { type: "object" },
                },
              }),
        },
        default: {
          description: "Request error",
          content: json({
            type: "object",
            required: ["error", "requestId"],
            properties: { error: string, requestId: string },
          }),
        },
      },
    };
    if (path.startsWith("/admin")) op.security = [{ editorialKey: [] }];
    if (method === "post")
      op.requestBody = {
        required: true,
        content: path.endsWith("transcribe")
          ? {
              "application/octet-stream": {
                schema: { type: "string", format: "binary" },
              },
            }
          : json(
              model
                ? { $ref: "#/components/schemas/" + model }
                : path.endsWith("speak")
                  ? {
                      type: "object",
                      required: ["text", "language"],
                      properties: {
                        text: string,
                        language: { enum: ["bn", "en"] },
                      },
                    }
                  : {
                      type: "object",
                      required: ["entity", "id", "action"],
                      properties: {
                        entity: { enum: ["document", "video"] },
                        id: string,
                        action: { enum: ["approved", "rejected"] },
                        available: { type: "boolean" },
                      },
                    },
            ),
      };
    paths[path] = { [method]: op };
  }
  return {
    openapi: "3.1.0",
    info: { title: "NirdeshLink API", version: "0.1.0" },
    servers: [{ url: "/api/v1" }],
    paths,
    components: {
      schemas,
      securitySchemes: { editorialKey: { type: "http", scheme: "bearer" } },
    },
  };
}
