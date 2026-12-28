import { screen } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { expect, test, vi } from "vitest";
import { renderInSession, stubApi } from "@/test/session";
import { AppShell } from "../app-shell";

const router = { replace: vi.fn() };
vi.mock("next/navigation", () => ({ useRouter: () => router, usePathname: () => "/night/3" }));

test("今いる画面のメニューに印を付ける", async () => {
  stubApi({});
  renderInSession(<AppShell>中身</AppShell>);
  expect(await screen.findByRole("link", { name: "夜の在庫チェック・発注" })).toHaveAttribute("aria-current", "page");
  expect(screen.getByRole("link", { name: "ホーム" })).not.toHaveAttribute("aria-current");
  expect(screen.getByText("中身")).toBeInTheDocument();
});

test("入力担当がいなければ「未選択」と出し、切り替えを開ける", async () => {
  stubApi({ "GET /login_staffs": { staffs: [] } }, null);
  renderInSession(<AppShell>中身</AppShell>);
  expect(await screen.findByText("未選択")).toBeInTheDocument();
  await userEvent.click(screen.getByRole("button", { name: "担当を切り替え" }));
  expect(await screen.findByRole("dialog", { name: "入力担当を切り替える" })).toBeInTheDocument();
});

test("ログアウトすると、ログイン画面に移る", async () => {
  const calls = stubApi({ "DELETE /session": undefined });
  renderInSession(<AppShell>中身</AppShell>);
  await userEvent.click(await screen.findByRole("button", { name: "ログアウト" }));
  await vi.waitFor(() => expect(router.replace).toHaveBeenCalledWith("/login"));
  expect(calls.at(-1)?.key).toBe("DELETE /session");
});
