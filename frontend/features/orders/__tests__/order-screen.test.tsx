import { fireEvent, screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { expect, test, vi } from "vitest";
import { apiError, renderInSession, stubApi } from "@/test/session";
import { OrderScreen } from "../order-screen";
import { issued, replies } from "./fixtures";

const router = { replace: vi.fn(), push: vi.fn() };
vi.mock("next/navigation", () => ({ useRouter: () => router }));

const open = async (more = {}) => {
  const calls = stubApi({ ...replies, ...more });
  renderInSession(<OrderScreen />);
  await screen.findByRole("heading", { name: "発注の確認" });
  return calls;
};
const sentOrder = (calls: { key: string; body: unknown }[]) => calls.find((it) => it.key === "POST /purchase_orders")?.body;
const issue = () => userEvent.click(screen.getByRole("button", { name: "発注書と仕分け表をつくる" }));

test("発注数を直すと、届く数に合わせて振り分けも直して送る", async () => {
  const calls = await open({ "POST /purchase_orders": { purchase_orders: [issued] } });
  await userEvent.click(screen.getByRole("button", { name: "醤油の発注数を1増やす" }));
  expect(screen.getByText("煮方 1・本在庫 4.4")).toBeInTheDocument();
  await issue();
  await waitFor(() => expect(sentOrder(calls)).toEqual({
    known_order_ids: [],
    lines: [{ supplier_item_id: 51, quantity: "3", unit_price: null, allocations: [{ stock_location_item_id: 11, planned_quantity: "1" }, { stock_location_item_id: 12, planned_quantity: "4.4" }] }],
  }));
});

test("よみがなで探して商品を足せる。数が 0 の行と置き場所は送らない", async () => {
  const calls = await open({ "POST /purchase_orders": { purchase_orders: [issued] } });
  await userEvent.type(screen.getByLabelText("商品を追加"), "しょうが");
  await userEvent.click(screen.getByRole("button", { name: /生姜/ }));
  await userEvent.clear(screen.getByLabelText("醤油の発注数"));
  await userEvent.type(screen.getByLabelText("生姜の単価"), "300");
  await issue();
  await waitFor(() => expect(sentOrder(calls)).toMatchObject({
    lines: [{ supplier_item_id: 52, quantity: "1", unit_price: "300", allocations: [{ stock_location_item_id: 13, planned_quantity: "1" }] }],
  }));
});

test("発注できない商品と、数えていない場所を知らせる", async () => {
  await open();
  expect(screen.getByText(/通常の仕入先が決まっていない商品/)).toHaveTextContent("柚子");
  expect(screen.getByText(/まだ確認していない場所/)).toHaveTextContent("本在庫");
});

test("今夜すでに出した発注書は、印刷と取り消しができ、追加のときに番号を送る", async () => {
  const calls = await open({ "GET /purchase_orders?page=1": { purchase_orders: [issued, { ...issued, id: 60, business_date: "2026-12-27" }] }, "POST /purchase_orders": { purchase_orders: [] }, "POST /purchase_orders/71/cancel": { purchase_order: issued } });
  const list = within(screen.getByRole("region", { name: "今夜の発注書" }));
  expect(list.getByRole("link", { name: "丸八の発注書を開く" })).toHaveAttribute("href", "/api/v1/purchase_orders/71/sheet");
  await issue();
  await waitFor(() => expect(sentOrder(calls)).toMatchObject({ known_order_ids: [71] }));
  await userEvent.click(await screen.findByRole("button", { name: "丸八の発注を取り消す" }));
  await userEvent.click(screen.getByRole("button", { name: "本当に取り消す" }));
  await waitFor(() => expect(calls.some((it) => it.key === "POST /purchase_orders/71/cancel")).toBe(true));
});

test("ほかの人が先に発注していたら、読み込み直しを案内する", async () => {
  await open({ "POST /purchase_orders": apiError(409, "conflict", "今の状態ではこの操作はできません。") });
  await issue();
  expect(await screen.findByRole("button", { name: "読み込み直す" })).toBeInTheDocument();
});

test("発注数を消して同じ数を入れ直しても、振り分けは元のまま", async () => {
  await open();
  const quantity = screen.getByLabelText("醤油の発注数");
  await userEvent.clear(quantity);
  await userEvent.type(quantity, "2");
  expect(screen.getByText("煮方 1・本在庫 2.6")).toBeInTheDocument();
});

test("今夜の発注書を読み終えてから、発注案を読む（間に出た注文を見落として二重に頼まないため）", async () => {
  let release = () => {};
  const waiting = new Promise<void>((resolve) => (release = resolve));
  const calls = stubApi({ ...replies, "GET /purchase_orders?page=1": async () => (await waiting, { purchase_orders: [] }) });
  renderInSession(<OrderScreen />);
  await waitFor(() => expect(calls.some((it) => it.key.startsWith("GET /purchase_orders"))).toBe(true));
  expect(calls.some((it) => it.key === "GET /purchase_order_proposal")).toBe(false);
  release();
  await waitFor(() => expect(calls.some((it) => it.key === "GET /purchase_order_proposal")).toBe(true));
});

test("↑↓ と Enter だけで商品を選べる。変換の確定の Enter では足さない", async () => {
  await open();
  const input = screen.getByRole("combobox", { name: "商品を追加" });
  await userEvent.type(input, "しょう{ArrowDown}{ArrowUp}{ArrowDown}");
  fireEvent.keyDown(input, { key: "Enter", isComposing: true });
  expect(screen.queryByLabelText("生姜の発注数")).not.toBeInTheDocument();
  await userEvent.type(input, "{Enter}");
  expect(screen.getByLabelText("生姜の発注数")).toHaveValue("1");
});

test("発注書が100件を超えても、続きまで読む", async () => {
  await open({ "GET /purchase_orders?page=1": { purchase_orders: [], next_page: 2 }, "GET /purchase_orders?page=2": { purchase_orders: [issued] } });
  expect(screen.getByRole("region", { name: "今夜の発注書" })).toHaveTextContent("丸八");
});
