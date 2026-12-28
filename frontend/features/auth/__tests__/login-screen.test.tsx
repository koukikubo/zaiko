import { render, screen } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { beforeEach, expect, it, vi } from "vitest";
import { LoginScreen } from "../login-screen";

vi.mock("next/navigation", () => ({ useRouter: () => ({ replace: vi.fn() }) }));
const fetchMock = vi.fn<typeof fetch>();
beforeEach(() => void vi.stubGlobal("fetch", fetchMock.mockReset()));

it("登録していない端末では、登録の画面を出す", async () => {
  fetchMock.mockResolvedValue(Response.json({ error: { code: "unauthenticated" } }, { status: 401 }));
  render(<LoginScreen />);
  expect(await screen.findByRole("heading", { name: "この端末を登録" })).toBeVisible();
});

it("つながらないときは、読み込み直せる", async () => {
  fetchMock.mockRejectedValueOnce(new Error("offline")).mockResolvedValueOnce(Response.json({ staffs: [{ id: 1, name: "松本" }] }));
  render(<LoginScreen />);
  await userEvent.click(await screen.findByRole("button", { name: "もう一度読み込む" }));
  expect(await screen.findByRole("heading", { name: "ログイン" })).toBeVisible();
});
