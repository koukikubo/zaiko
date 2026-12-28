import { afterEach, beforeEach, expect, it, vi } from "vitest";
import { api, setCsrfToken } from "../client";

const fetchMock = vi.fn<typeof fetch>();
beforeEach(() => void vi.stubGlobal("fetch", fetchMock.mockReset()));
afterEach(() => setCsrfToken(null));

it("書き込みにだけ CSRF トークンを付ける", async () => {
  fetchMock.mockImplementation(async () => Response.json({}));
  setCsrfToken("t");
  await api("/items");
  await api("/items", { method: "POST", body: { name: "醤油" } });
  expect(fetchMock.mock.calls[0][1]?.headers).not.toHaveProperty("X-CSRF-Token");
  expect(fetchMock.mock.calls[1]).toMatchObject(["/api/v1/items", { body: '{"name":"醤油"}', headers: { "X-CSRF-Token": "t" } }]);
});

it("API のエラーは、番号と理由つきで投げる", async () => {
  fetchMock.mockResolvedValue(Response.json({ error: { code: "forbidden", message: "権限がありません。" } }, { status: 403 }));
  await expect(api("/items")).rejects.toMatchObject({ status: 403, code: "forbidden", message: "権限がありません。" });
});

it("JSON でないエラーと、通信の失敗も同じ形にする", async () => {
  fetchMock.mockResolvedValueOnce(new Response("<html>", { status: 500 })).mockRejectedValueOnce(new Error("offline"));
  await expect(api("/items")).rejects.toMatchObject({ status: 500, code: "unknown" });
  await expect(api("/items")).rejects.toMatchObject({ status: 0, code: "network" });
});
