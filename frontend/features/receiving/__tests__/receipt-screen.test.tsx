import { screen, waitFor } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { beforeEach, expect, test, vi } from "vitest";
import { renderInSession, stubApi } from "@/test/session";
import { ReceiptScreen } from "../receipt-screen";

const router = { replace: vi.fn(), push: vi.fn() };
vi.mock("next/navigation", () => ({ useRouter: () => router }));
beforeEach(() => void router.push.mockReset());

const line = (id: number, place: string, planned: string, price = "3200.0") => ({
  id, supplier_item_id: 51, planned_quantity: planned, received_quantity: planned, diff_code_id: null, unit_price: price,
  item: { id: 31, name: "鯛" }, unit: "kg", stock_location: { id, name: place },
});
const receipt = { id: 8, purchase_order_id: 3, status: "sorting", lock_version: 1, supplier: { id: 5, name: "魚辰" }, lines: [line(1, "板場", "2.0"), line(2, "焼き場", "1.0")] };
const replies = {
  "GET /receipts/8": { receipt },
  "GET /code_types?page=1": { code_types: [{ id: 7, code: "RECEIPT_DIFF" }] },
  "GET /code_types/7/code_values?page=1": { code_values: [{ id: 70, name: "数量違い" }] },
  "PATCH /receipts/8": { receipt: { ...receipt, lock_version: 2 } },
  "POST /receipts/8/complete": { receipt: { ...receipt, status: "completed" } },
};
const open = async (more = {}) => {
  const calls = stubApi({ ...replies, ...more });
  renderInSession(<ReceiptScreen receiptId={8} />);
  await screen.findByRole("heading", { name: "魚辰" });
  return calls;
};

test("予定どおりなら、押すだけで仕分完了になる", async () => {
  const calls = await open();
  await userEvent.click(screen.getByRole("button", { name: "予定どおり届いた（仕分完了）" }));
  await waitFor(() => expect(router.push).toHaveBeenCalledWith("/receiving"));
  expect(calls.at(-1)).toEqual({ key: "POST /receipts/8/complete", body: { lock_version: 1 } });
  expect(calls.some((it) => it.key.startsWith("PATCH"))).toBe(false);
});

test("届いた合計が足りないときは、場所ごとの案を入れ、理由を選んで完了する", async () => {
  const calls = await open({ "GET /receipts/8/shortage?supplier_item_id=51&received_quantity=2": { lines: [{ id: 1, received_quantity: "2.0" }, { id: 2, received_quantity: "0.0" }] } });
  await userEvent.click(screen.getByRole("button", { name: "鯛の数を直す" }));
  await userEvent.click(screen.getByRole("button", { name: "鯛の届いた合計を1減らす" }));
  await userEvent.click(screen.getByRole("button", { name: "この合計で振り分ける" }));
  await waitFor(() => expect(screen.getByLabelText("鯛・焼き場に入れた数")).toHaveValue("0"));
  await userEvent.selectOptions(screen.getByLabelText("鯛が違った理由"), "数量違い");
  await userEvent.click(screen.getByRole("button", { name: "この内容で仕分完了" }));
  await waitFor(() => expect(router.push).toHaveBeenCalled());
  expect(calls.slice(-2)).toEqual([
    { key: "PATCH /receipts/8", body: { lock_version: 1, lines: [
      { id: 1, received_quantity: "2", diff_code_id: null, unit_price: "3200.0" }, { id: 2, received_quantity: "0", diff_code_id: 70, unit_price: "3200.0" },
    ] } },
    { key: "POST /receipts/8/complete", body: { lock_version: 2 } },
  ]);
});

test("理由を選ばないうちは、完了させない", async () => {
  const calls = await open();
  await userEvent.click(screen.getByRole("button", { name: "鯛の数を直す" }));
  await userEvent.click(screen.getByRole("button", { name: "鯛・焼き場に入れた数を1減らす" }));
  await userEvent.click(screen.getByRole("button", { name: "この内容で仕分完了" }));
  expect(screen.getByLabelText("鯛が違った理由")).toBeInvalid();
  expect(calls.some((it) => /PATCH|POST/.test(it.key))).toBe(false);
});

test("単価が未設定の商品では、単価を入れられる", async () => {
  const calls = await open({ "GET /receipts/8": { receipt: { ...receipt, lines: [line(1, "板場", "2.0", "0.0")] } } });
  await userEvent.type(screen.getByLabelText("鯛の単価"), "3000");
  await userEvent.click(screen.getByRole("button", { name: "この内容で仕分完了" }));
  await waitFor(() => expect(calls.find((it) => it.key.startsWith("PATCH"))?.body).toMatchObject({ lines: [{ id: 1, unit_price: "3000" }] }));
});

test("合計を直しただけで振り分けていなければ、完了させない", async () => {
  const calls = await open();
  await userEvent.click(screen.getByRole("button", { name: "鯛の数を直す" }));
  await userEvent.click(screen.getByRole("button", { name: "鯛の届いた合計を1減らす" }));
  await userEvent.click(screen.getByRole("button", { name: /仕分完了/ }));
  expect(await screen.findByRole("alert")).toHaveTextContent("鯛の合計が、場所ごとの数と合いません");
  expect(calls.some((it) => /PATCH|POST/.test(it.key))).toBe(false);
});

test("保存の返事を待つ間は、数を直させない", async () => {
  await open({ "PATCH /receipts/8": () => new Promise(() => {}) });
  await userEvent.click(screen.getByRole("button", { name: "鯛の数を直す" }));
  await userEvent.click(screen.getByRole("button", { name: "鯛・焼き場に入れた数を1減らす" }));
  await userEvent.selectOptions(screen.getByLabelText("鯛が違った理由"), "数量違い");
  await userEvent.click(screen.getByRole("button", { name: "途中まで保存" }));
  expect(screen.getByLabelText("鯛・焼き場に入れた数")).toBeDisabled();
});

test("合計を直した後に単価を入れても合計は残り、振り分けの返事を待つ間は直させない", async () => {
  const free = { ...receipt, lines: receipt.lines.map((it) => ({ ...it, unit_price: "0.0" })) };
  await open({ "GET /receipts/8": { receipt: free }, "GET /receipts/8/shortage?supplier_item_id=51&received_quantity=2": () => new Promise(() => {}) });
  await userEvent.click(screen.getByRole("button", { name: "鯛の数を直す" }));
  await userEvent.click(screen.getByRole("button", { name: "鯛の届いた合計を1減らす" }));
  await userEvent.type(screen.getByLabelText("鯛の単価"), "3000");
  expect(screen.getByLabelText("鯛の届いた合計")).toHaveValue("2");
  await userEvent.click(screen.getByRole("button", { name: "この合計で振り分ける" }));
  expect(screen.getByLabelText("鯛の単価")).toBeDisabled();
});
