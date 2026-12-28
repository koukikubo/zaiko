import { render, screen, waitFor } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { beforeEach, expect, it, vi } from "vitest";
import { HomeScreen } from "../home-screen";

const router = { replace: vi.fn() };
vi.mock("next/navigation", () => ({ useRouter: () => router }));
const fetchMock = vi.fn<typeof fetch>();
beforeEach(() => {
  router.replace.mockReset();
  vi.stubGlobal("fetch", fetchMock.mockReset());
});

it("ログインしていなければ、ログイン画面へ移る", async () => {
  fetchMock.mockResolvedValue(Response.json({ error: { code: "unauthenticated" } }, { status: 401 }));
  render(<HomeScreen />);
  await waitFor(() => expect(router.replace).toHaveBeenCalledWith("/login"));
});

it("ログアウトには CSRF トークンを付ける", async () => {
  const session = { store: { name: "浅井" }, staff: { id: 1, name: "松本", role: "manager" }, operator: null, csrf_token: "t" };
  fetchMock.mockResolvedValueOnce(Response.json(session)).mockResolvedValueOnce(new Response(null, { status: 204 }));
  render(<HomeScreen />);
  await userEvent.click(await screen.findByRole("button", { name: "ログアウト" }));
  expect(fetchMock.mock.calls[1][1]).toMatchObject({ method: "DELETE", headers: { "X-CSRF-Token": "t" } });
  expect(router.replace).toHaveBeenCalledWith("/login");
});
