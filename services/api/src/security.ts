import { createHash, timingSafeEqual } from "node:crypto";
import type { Request, RequestHandler } from "express";
import { Problem } from "./validation.js";
export type Role = "admin" | "editor" | "reviewer";
type Principal = { role: Role; name: string; key: string };
export function principals(): Principal[] {
  const values: Principal[] = [];
  for (const role of ["admin", "editor", "reviewer"] as const) {
    const key = process.env[role.toUpperCase() + "_KEY"];
    if (key) values.push({ role, name: role, key });
  }
  if (process.env.ADMIN_PRINCIPALS)
    values.push(...JSON.parse(process.env.ADMIN_PRINCIPALS));
  const keys = new Set<string>();
  for (const p of values) {
    if (
      !["admin", "editor", "reviewer"].includes(p.role) ||
      !p.name ||
      typeof p.key !== "string" ||
      p.key.length < 32 ||
      keys.has(p.key)
    )
      throw Error("Invalid or duplicate editorial credential");
    keys.add(p.key);
  }
  return values;
}
export function same(a: string, b: string) {
  const hash = (s: string) => createHash("sha256").update(s).digest();
  return timingSafeEqual(hash(a), hash(b));
}
export function authorize(users: Principal[], roles: Role[]): RequestHandler {
  return (req, res, next) => {
    const token = (req.get("authorization") ?? "").replace(/^Bearer /, "");
    const user = users.find((p) => same(token, p.key));
    if (!user) return next(new Problem(401, "Editorial sign-in required"));
    if (!roles.includes(user.role))
      return next(new Problem(403, "This role cannot perform that action"));
    res.locals.actor = user.name;
    res.locals.role = user.role;
    next();
  };
}
export function internal(req: Request) {
  const key = process.env.INTERNAL_KEY;
  if (
    !key ||
    key.length < 32 ||
    !same(req.get("authorization") ?? "", "Bearer " + key)
  )
    throw new Problem(401, "Private service credential required");
}
