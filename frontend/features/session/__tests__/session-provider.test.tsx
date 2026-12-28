import { act, render, screen } from "@testing-library/react";
import { afterEach, beforeEach, expect, test, vi } from "vitest";
import { SessionProvider, useSession } from "../session-provider";

const replace = vi.fn();
const router = { replace };
vi.mock("next/navigation", () => ({ useRouter: () => router }));

const manager = { id: 1, name: "松本", role: "manager" };
const body = { store: { name: "浅井" }, staff: manager, operator: manager, csrf_token: "t" };
const fetchMock = vi.fn();
beforeEach(() => {
  replace.mockReset();
  localStorage.clear();
  fetchMock.mockReset();
  vi.stubGlobal("fetch", fetchMock);
});
afterEach(() => void vi.useRealTimers());

const Name = () => <p>入力担当: {useSession().session.operator?.name ?? "未選択"}</p>;
const show = () => render(<SessionProvider><Name /></SessionProvider>);

test("ログイン中なら、中の画面に入力担当を渡す", async () => {
  fetchMock.mockResolvedValue(Response.json(body));
  show();
  expect(await screen.findByText("入力担当: 松本")).toBeInTheDocument();
});

test("ログインが切れていれば、ログイン画面に移る", async () => {
  fetchMock.mockResolvedValue(Response.json({ error: { code: "unauthenticated" } }, { status: 401 }));
  show();
  await vi.waitFor(() => expect(replace).toHaveBeenCalledWith("/login"));
});

test("10分間操作がなければ、入力担当を未選択に戻す", async () => {
  vi.useFakeTimers();
  fetchMock.mockResolvedValue(Response.json(body));
  show();
  await act(() => vi.advanceTimersByTimeAsync(9 * 60_000));
  expect(screen.getByText("入力担当: 松本")).toBeInTheDocument();
  await act(() => vi.advanceTimersByTimeAsync(61_000));
  expect(screen.getByText("入力担当: 未選択")).toBeInTheDocument();
});

test("別のタブで入力担当を切り替えたら、このタブの表示も合わせる", async () => {
  fetchMock.mockImplementation(async () => Response.json(body));
  show();
  await screen.findByText("入力担当: 松本");
  const other = new BroadcastChannel("zaiko:operator");
  other.postMessage({ id: 2, name: "山本", role: "staff" });
  expect(await screen.findByText("入力担当: 山本")).toBeInTheDocument();
  other.close();
});

test("別のタブで操作していれば、このタブの入力担当も残す", async () => {
  vi.useFakeTimers();
  fetchMock.mockImplementation(async () => Response.json(body));
  show();
  await act(() => vi.advanceTimersByTimeAsync(9 * 60_000));
  localStorage.setItem("zaiko:used-at", String(Date.now()));
  await act(() => vi.advanceTimersByTimeAsync(5 * 60_000));
  expect(screen.getByText("入力担当: 松本")).toBeInTheDocument();
});
