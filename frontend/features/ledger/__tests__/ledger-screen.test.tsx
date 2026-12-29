import { screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { expect, test, vi } from "vitest";
import { renderInSession, staff, stubApi } from "@/test/session";
import { LedgerScreen } from "../ledger-screen";

const router = { replace: vi.fn() };
vi.mock("next/navigation", () => ({ useRouter: () => router }));

const entry = (id: number, type: string, quantity: string, corrected = false) => ({
  id, business_date: "2026-12-29", entry_type: type, quantity, created_at: "2026-12-29T03:00:00Z", item: { id: 31, name: "醤油" }, stock_location: { id: 2, name: "倉庫" },
  recorded_by: { id: 1, name: "松本" }, reason: null, corrected,
});
const LIST = "GET /inventory_ledger_entries";
const entries = [entry(9, "loss", "-3.0"), entry(8, "receive", "6.0", true), entry(7, "reversal", "-6.0"), entry(6, "nightly_count", "-1.0")];
const replies = {
  "GET /stock_locations?page=1": { stock_locations: [{ id: 2, name: "倉庫" }] },
  [`${LIST}?page=1`]: { inventory_ledger_entries: entries, next_page: 2 },
  [`${LIST}?page=2`]: { inventory_ledger_entries: [entry(1, "receive", "2.0")], next_page: null },
  [`${LIST}?entry_type=loss&page=1`]: { inventory_ledger_entries: [entries[0]], next_page: null },
  "GET /code_types?page=1": { code_types: [{ id: 7, code: "CORRECTION_REASON" }] },
  "GET /code_types/7/code_values?page=1": { code_values: [{ id: 71, name: "入力まちがい" }] },
};
const row = async (name: RegExp) => within(await screen.findByRole("row", { name }));

test("種類で絞り、次のページへ進む", async () => {
  const calls = stubApi(replies);
  renderInSession(<LedgerScreen />);
  await userEvent.click(await screen.findByRole("button", { name: "次の100件" }));
  await waitFor(() => expect(calls.at(-1)?.key).toBe(`${LIST}?page=2`));
  await userEvent.selectOptions(screen.getByRole("combobox", { name: "種類" }), "ロス");
  await waitFor(() => expect(calls.at(-1)?.key).toBe(`${LIST}?entry_type=loss&page=1`)); // 絞り直したら1ページ目から
});

test("ロスの訂正は、減った数として入れ、マイナスで送る", async () => {
  const calls = stubApi({ ...replies, "POST /inventory_ledger_entries/9/correct": { inventory_ledger_entries: [] } });
  renderInSession(<LedgerScreen />);
  await userEvent.click((await row(/ロス/)).getByRole("button", { name: /訂正する/ }));
  const quantity = await screen.findByRole("textbox", { name: "正しい数" });
  expect(quantity).toHaveValue("3");
  expect(screen.queryByRole("radio")).not.toBeInTheDocument(); // ロスが増えることはない
  await userEvent.clear(quantity);
  await userEvent.type(quantity, "2");
  await userEvent.selectOptions(screen.getByLabelText(/理由/), "入力まちがい");
  await userEvent.click(screen.getByRole("button", { name: "この内容で訂正する" }));
  expect(await screen.findByText("訂正しました。")).toBeInTheDocument();
  expect(calls.find((it) => it.key.endsWith("/correct"))?.body).toEqual({ correct_quantity: "-2", reason_code_id: 71 });
});

test("在庫チェックの差は、増えた・減ったも選べる", async () => {
  const calls = stubApi({ ...replies, "POST /inventory_ledger_entries/6/correct": { inventory_ledger_entries: [] } });
  renderInSession(<LedgerScreen />);
  await userEvent.click((await row(/在庫チェックの差/)).getByRole("button", { name: /訂正する/ }));
  expect(await screen.findByRole("radio", { name: "減った" })).toBeChecked();
  await userEvent.click(screen.getByRole("radio", { name: "増えた" }));
  await userEvent.selectOptions(screen.getByLabelText(/理由/), "入力まちがい");
  await userEvent.click(screen.getByRole("button", { name: "この内容で訂正する" }));
  await waitFor(() => expect(calls.find((it) => it.key.endsWith("/correct"))?.body).toEqual({ correct_quantity: "1", reason_code_id: 71 }));
});

test("訂正済みの行・打ち消しの行と、一般スタッフには、訂正を出さない", async () => {
  stubApi(replies);
  const { unmount } = renderInSession(<LedgerScreen />);
  expect((await row(/仕入/)).getByText("訂正済み")).toBeInTheDocument();
  expect((await row(/仕入/)).queryByRole("button")).not.toBeInTheDocument();
  expect((await row(/打ち消し/)).queryByRole("button")).not.toBeInTheDocument();
  unmount();
  stubApi(replies, staff);
  renderInSession(<LedgerScreen />);
  await row(/ロス/);
  expect(screen.queryByRole("button", { name: /訂正する/ })).not.toBeInTheDocument();
});
