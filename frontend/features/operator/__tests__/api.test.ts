import { beforeEach, expect, test, vi } from "vitest";
import { setCsrfToken } from "@/lib/api/client";
import { selectOperator, setPin } from "../api";

const fetchMock = vi.fn();
beforeEach(() => {
  fetchMock.mockReset();
  vi.stubGlobal("fetch", fetchMock);
  setCsrfToken("token");
});

test("選んだ人と PIN を送り、新しい入力担当を返す", async () => {
  const operator = { id: 2, name: "山本", role: "staff" };
  fetchMock.mockResolvedValue(Response.json({ operator }));

  await expect(selectOperator(2, "1234")).resolves.toEqual(operator);
  const [url, init] = fetchMock.mock.calls[0]!;
  expect([url, init.method, JSON.parse(init.body)]).toEqual(["/api/v1/operator", "PATCH", { staff_id: 2, pin: "1234" }]);
});

test("PIN の設定では、パスワードも送る", async () => {
  fetchMock.mockResolvedValue(new Response(null, { status: 204 }));

  await setPin("password-for-test", "123456");
  const [url, init] = fetchMock.mock.calls[0]!;
  expect([url, init.method, JSON.parse(init.body)]).toEqual(["/api/v1/operator/pin", "PUT", { password: "password-for-test", pin: "123456" }]);
});
