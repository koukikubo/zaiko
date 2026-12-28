// @vitest-environment node
import { beforeEach, expect, it, vi } from "vitest";
import { proxyToRails } from "../proxy-to-rails";
import { MAX_BODY_BYTES } from "../read-body";

const fetchMock = vi.fn<typeof fetch>();
const call = (path: string, init?: RequestInit) => proxyToRails(new Request(`http://localhost:3001${path}`, init));

beforeEach(() => {
  vi.stubEnv("RAILS_API_URL", "http://rails:3000");
  vi.stubGlobal("fetch", fetchMock.mockReset());
  vi.spyOn(console, "error").mockImplementation(() => {});
});

it("検索条件ごと Rails へ渡し、本文はそのまま返す", async () => {
  fetchMock.mockResolvedValue(new Response(new Uint8Array([0, 255])));
  const response = await call("/api/v1/items?q=a&page=2");
  expect(String(fetchMock.mock.calls[0][0])).toBe("http://rails:3000/api/v1/items?q=a&page=2");
  expect(new Uint8Array(await response.arrayBuffer())).toEqual(new Uint8Array([0, 255]));
});

it("204 は本文なしで返す", async () => {
  fetchMock.mockResolvedValue(new Response(null, { status: 204 }));
  expect((await call("/api/v1/session", { method: "DELETE" })).status).toBe(204);
});

it("おかしなパスと大きすぎる本文は、Rails へ渡さない", async () => {
  expect((await call("/api/v1/../../admin")).status).toBe(400);
  expect((await call("/api/v1/items", { method: "POST", body: "a".repeat(MAX_BODY_BYTES + 1) })).status).toBe(413);
  expect(fetchMock).not.toHaveBeenCalled();
});

it("Rails のリダイレクトには付いていかない", async () => {
  fetchMock.mockResolvedValue(new Response(null, { status: 302, headers: { Location: "http://169.254.169.254/" } }));
  const response = await call("/api/v1/items");
  expect(fetchMock.mock.calls[0][1]?.redirect).toBe("manual");
  expect(response.status).toBe(502);
  expect(response.headers.get("location")).toBeNull();
});

it("つながらないときは、内部の情報を出さずに 502 を返す", async () => {
  fetchMock.mockRejectedValue(new Error("connect ECONNREFUSED rails:3000"));
  const response = await call("/api/v1/items");
  expect(response.status).toBe(502);
  expect(await response.text()).not.toContain("rails");
});
