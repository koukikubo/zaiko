import { screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { expect, test, vi } from "vitest";
import { renderInSession, stubApi } from "@/test/session";
import { StockScreen } from "../stock-screen";

const router = { replace: vi.fn() };
vi.mock("next/navigation", () => ({ useRouter: () => router }));

const stock = (id: number, name: string, quantity: string, difference: string, counted: string | null) => ({
  stock_location_item_id: id, item: { id: id + 30, code: `0000${id}`, name }, unit: "本", stock_location: { id: 2, name: "倉庫" },
  par_quantity: "5.0", quantity, difference, last_counted_at: counted,
});
const stocks = [stock(1, "醤油", "2.0", "-3.0", "2026-12-28T13:05:00Z"), stock(2, "みりん", "5.0", "0.0", null)];
const replies = {
  "GET /stock_locations?page=1": { stock_locations: [{ id: 2, name: "倉庫", is_main_stock: true }] },
  "GET /stocks?page=1": { stocks },
  "GET /stocks?stock_location_id=2&page=1": { stocks },
  "GET /stocks?q=%E3%81%BF&stock_location_id=2&page=1": { stocks: [stocks[1]] },
};

test("今の数・定数との過不足・最後に数えた日時を出し、足りない物だけに絞れる", async () => {
  stubApi(replies);
  renderInSession(<StockScreen />);
  const row = within(await screen.findByRole("row", { name: /醤油/ }));
  expect(row.getByText("3 足りない")).toBeInTheDocument();
  expect(row.getByText("12/28 22:05")).toBeInTheDocument();
  expect(row.getByRole("link", { name: "醤油（倉庫）のロスを登録" })).toHaveAttribute("href", "/losses?placement=1");
  expect(row.getByRole("link", { name: "醤油（倉庫）の出入りを見る" })).toHaveAttribute("href", "/ledger?item=31&location=2");
  expect(within(screen.getByRole("row", { name: /みりん/ })).getByText("まだ")).toBeInTheDocument();
  await userEvent.click(screen.getByRole("checkbox", { name: "足りない物だけ" }));
  expect(screen.queryByRole("row", { name: /みりん/ })).not.toBeInTheDocument();
});

test("場所と商品名で絞る", async () => {
  const calls = stubApi(replies);
  renderInSession(<StockScreen />);
  await userEvent.selectOptions(await screen.findByRole("combobox", { name: "場所" }), await screen.findByRole("option", { name: "倉庫" }));
  await userEvent.type(screen.getByRole("searchbox", { name: "商品名・よみがな" }), "み{Enter}");
  await waitFor(() => expect(calls.at(-1)?.key).toBe("GET /stocks?q=%E3%81%BF&stock_location_id=2&page=1"));
  await waitFor(() => expect(screen.queryByRole("row", { name: /醤油/ })).not.toBeInTheDocument());
});
