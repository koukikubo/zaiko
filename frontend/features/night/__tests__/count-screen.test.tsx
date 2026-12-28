import { screen, waitFor } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { beforeEach, expect, test, vi } from "vitest";
import { apiError, renderInSession, stubApi } from "@/test/session";
import { CountScreen } from "../count-screen";

const router = { replace: vi.fn(), push: vi.fn() };
vi.mock("next/navigation", () => ({ useRouter: () => router }));
beforeEach(() => void router.push.mockReset());

const line = (id: number, name: string, counted: string | null) =>
  ({ id, stock_location_item_id: id * 10, book_quantity: "2.0", counted_quantity: counted, item: { id, name }, unit: "本", decimal_places: 1 });
const count = { id: 9, stock_location_id: 1, status: "draft", lock_version: 3, lines: [line(1, "醤油", null), line(2, "みりん", "1.0")] };
const started = {
  "GET /receipts/pending": { pending: [] },
  "GET /stock_locations?page=1": { stock_locations: [{ id: 1, name: "煮方" }, { id: 2, name: "本在庫" }] },
  "GET /inventory_counts": { inventory_counts: [count] },
  "GET /inventory_counts/9": { inventory_count: count },
  "GET /stocks?stock_location_id=1&page=1": { stocks: [{ stock_location_item_id: 10, par_quantity: "5.0" }, { stock_location_item_id: 20, par_quantity: "1.0" }] },
};

test("始めていない場所では、押したときに初めて在庫チェックを作る", async () => {
  const calls = stubApi({ ...started, "GET /inventory_counts": { inventory_counts: [] }, "POST /inventory_counts": { inventory_count: count } });
  renderInSession(<CountScreen locationId={1} />);
  await userEvent.click(await screen.findByRole("button", { name: "煮方を数え始める" }));
  await waitFor(() => expect(calls.find((it) => it.key.startsWith("POST"))?.body).toEqual({ stock_location_id: 1 }));
});

test("残りを直すと、定数に足りない数が変わる", async () => {
  stubApi(started);
  renderInSession(<CountScreen locationId={1} />);
  await userEvent.type(await screen.findByLabelText("醤油の残り"), "1.5");
  expect(screen.getByText("足りない数 3.5 本")).toBeInTheDocument();
});

test("空の所に帳簿の数を入れ、保存してから確定し、次の場所へ進む", async () => {
  const calls = stubApi({
    ...started,
    "PATCH /inventory_counts/9": { inventory_count: { ...count, lock_version: 4 } },
    "POST /inventory_counts/9/confirm": { inventory_count: { ...count, status: "confirmed", lock_version: 5 } },
  });
  renderInSession(<CountScreen locationId={1} />);
  await userEvent.click(await screen.findByRole("button", { name: "空の所に帳簿の数を入れる" }));
  await userEvent.click(screen.getByRole("button", { name: "確認済みにして 本在庫へ" }));
  await waitFor(() => expect(router.push).toHaveBeenCalledWith("/night/2"));
  expect(calls.slice(-2)).toEqual([
    { key: "PATCH /inventory_counts/9", body: { lock_version: 3, lines: [{ id: 1, counted_quantity: "2" }, { id: 2, counted_quantity: "1" }] } },
    { key: "POST /inventory_counts/9/confirm", body: { lock_version: 4 } },
  ]);
});

test("空の商品があれば、確定の前に一度聞く", async () => {
  const calls = stubApi(started);
  renderInSession(<CountScreen locationId={1} />);
  await userEvent.click(await screen.findByRole("button", { name: "確認済みにして 本在庫へ" }));
  expect(screen.getByRole("alert")).toHaveTextContent("1品が空です");
  expect(screen.getByRole("button", { name: "空のまま確認済みにする" })).toBeInTheDocument();
  expect(calls.some((it) => it.key.startsWith("PATCH"))).toBe(false);
});

test("ほかの人が先に変えていたら、読み込み直しを案内する", async () => {
  stubApi({ ...started, "PATCH /inventory_counts/9": apiError(409, "stale_object", "ほかの人が先に変更しました。") });
  renderInSession(<CountScreen locationId={1} />);
  await userEvent.click(await screen.findByRole("button", { name: "途中まで保存" }));
  expect(await screen.findByRole("button", { name: "読み込み直す" })).toBeInTheDocument();
});
