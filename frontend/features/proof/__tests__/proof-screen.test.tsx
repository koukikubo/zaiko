import { fireEvent, screen, waitFor } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { expect, test, vi } from "vitest";
import { renderInSession, staff, stubApi } from "@/test/session";
import { ProofScreen } from "../proof-screen";

const router = { replace: vi.fn() };
vi.mock("next/navigation", () => ({ useRouter: () => router }));

const row = { business_date: "2026-12-28", entered_at: "2026-12-28T15:10:00Z", slip: "訂正", number: 9, operation: "訂正", staff: "松本", item: "醤油", place: "倉庫", before: "-3.0", after: "-2.0", unit: "本", reason: "入力まちがい" };
const query = (from: string, to: string, more = "") => `/proof_list?from=${from}&to=${to}&basis=business_date${more}`;

test("期間と見方を変えて読み直し、同じ条件で PDF・CSV を出す", async () => {
  const calls = stubApi({
    [`GET ${query("2026-12-23", "2026-12-29")}`]: { rows: [] },
    [`GET ${query("2026-12-28", "2026-12-29")}`]: { rows: [] },
    [`GET ${query("2026-12-28", "2026-12-29", "&history=true")}`]: { rows: [row] },
  });
  renderInSession(<ProofScreen today="2026-12-29" />);
  expect(await screen.findByText("この条件に当てはまる記録はありません。")).toBeInTheDocument();
  fireEvent.change(screen.getByLabelText("から"), { target: { value: "2026-12-28" } });
  await userEvent.click(screen.getByRole("checkbox", { name: "修正履歴を含める" }));
  expect(await screen.findByRole("row", { name: /12\/29 00:10 訂正 9 訂正 松本 醤油 倉庫 -3 -2 本 入力まちがい/ })).toBeInTheDocument();
  const params = query("2026-12-28", "2026-12-29", "&history=true").split("?")[1];
  expect(screen.getByRole("link", { name: "PDF で出す" })).toHaveAttribute("href", `/api/v1/proof_list.pdf?${params}`);
  expect(screen.getByRole("link", { name: "CSV で出す" })).toHaveAttribute("href", `/api/v1/proof_list.csv?${params}`);
  expect(calls).toHaveLength(4); // ログインの状態と、条件3つ
});

test.each([["2026-11-28", "期間は31日分までです。"], ["2026-12-30", "「から」を「まで」より前の日にしてください。"], ["", "日付を入れてください。"]])("期間が正しくなければ、送らずに伝える（%s）", async (from, message) => {
  const calls = stubApi({ [`GET ${query("2026-12-23", "2026-12-29")}`]: { rows: [] } });
  renderInSession(<ProofScreen today="2026-12-29" />);
  await screen.findByText(/当てはまる記録はありません/);
  fireEvent.change(screen.getByLabelText("から"), { target: { value: from } });
  expect(await screen.findByText(message)).toBeInTheDocument();
  expect(screen.queryByRole("link", { name: "PDF で出す" })).not.toBeInTheDocument();
  expect(calls).toHaveLength(2);
});

test("管理者でなければ読まない", async () => {
  const calls = stubApi({}, staff);
  renderInSession(<ProofScreen today="2026-12-29" />);
  expect(await screen.findByText(/使えるのは管理者だけです/)).toBeInTheDocument();
  await waitFor(() => expect(calls).toHaveLength(1));
});
