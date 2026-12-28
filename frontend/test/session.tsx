import { render } from "@testing-library/react";
import type { ReactNode } from "react";
import { vi } from "vitest";
import { SessionProvider } from "@/features/session/session-provider";

export const manager = { id: 1, name: "松本", role: "manager" };
export const staff = { id: 2, name: "山本", role: "staff" };
type Reply = unknown | ((body: unknown) => unknown);

// テスト用の API。「GET /items」の形で返事を決め、送られた要求を calls に残す。Response を渡せばそのまま返す
export function stubApi(replies: Record<string, Reply>, operator: typeof manager | null = manager) {
  const calls: { key: string; body: unknown }[] = [];
  const all: Record<string, Reply> = { "GET /session": { store: { name: "浅井" }, staff: manager, operator, csrf_token: "t" }, ...replies };
  vi.stubGlobal("fetch", async (url: string, init: RequestInit = {}) => {
    const key = `${init.method ?? "GET"} ${url.replace("/api/v1", "")}`;
    const body = init.body ? JSON.parse(String(init.body)) : undefined;
    calls.push({ key, body });
    if (!(key in all)) throw new Error(`返事を決めていない要求: ${key}`);
    const reply = typeof all[key] === "function" ? await (all[key] as (body: unknown) => unknown)(body) : all[key];
    if (reply instanceof Response) return reply.clone();
    return reply === undefined ? new Response(null, { status: 204 }) : Response.json(reply);
  });
  return calls;
}

export const apiError = (status: number, code: string, message = code, details?: unknown) =>
  Response.json({ error: { code, message, details } }, { status });
export const renderInSession = (ui: ReactNode) => render(<SessionProvider>{ui}</SessionProvider>);
