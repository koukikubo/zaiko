import { screen, waitFor } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { expect, test, vi } from "vitest";
import { apiError, renderInSession, stubApi } from "@/test/session";
import { LossScreen } from "../loss-screen";

const router = { replace: vi.fn() };
vi.mock("next/navigation", () => ({ useRouter: () => router }));

const stock = (id: number, name: string, placeId: number, place: string) => ({
  stock_location_item_id: id, item: { id: id + 30, code: "1", name }, unit: "本", stock_location: { id: placeId, name: place }, par_quantity: "5.0", quantity: "2.0", difference: "-3.0", last_counted_at: null,
});
const entry = { id: 9, business_date: "2026-12-29", entry_type: "loss", quantity: "-3.0", created_at: "2026-12-29T03:00:00Z", item: { id: 31, name: "醤油" }, stock_location: { id: 2, name: "倉庫" }, recorded_by: { id: 1, name: "松本" }, reason: "期限切れ", corrected: false };
const replies = {
  "GET /stocks?page=1": { stocks: [stock(1, "醤油", 2, "倉庫"), stock(2, "鯛", 3, "板場")] },
  "GET /code_types?page=1": { code_types: [{ id: 7, code: "LOSS_REASON" }] },
  "GET /code_types/7/code_values?page=1": { code_values: [{ id: 70, name: "期限切れ" }] },
};
const LOSS = "POST /inventory_ledger_entries/record_loss";
const sent = (calls: { key: string; body: unknown }[]) => calls.filter((it) => it.key === LOSS).map((it) => it.body as Record<string, unknown>);
async function fill() {
  await userEvent.selectOptions(await screen.findByLabelText(/場所/), "倉庫");
  expect(screen.queryByRole("option", { name: "鯛" })).not.toBeInTheDocument(); // その場所にある物だけ
  await userEvent.selectOptions(screen.getByLabelText(/商品/), "醤油");
  await userEvent.type(screen.getByRole("textbox", { name: "減った数" }), "3");
  await userEvent.selectOptions(screen.getByLabelText(/理由/), "期限切れ");
}

test("帳簿より多いときは理由を出し、確かめてから、同じ番号で登録する", async () => {
  const warning = apiError(422, "confirmation_required", "確かめてください。", [{ code: "exceeds_stock", stock_quantity: "2.0" }]);
  const calls = stubApi({ ...replies, [LOSS]: (body: unknown) => ((body as { acknowledged: string[] }).acknowledged.length ? { inventory_ledger_entry: entry } : warning) });
  renderInSession(<LossScreen />);
  await fill();
  await userEvent.click(screen.getByRole("button", { name: "ロスを登録" }));
  expect(await screen.findByText(/帳簿の在庫（2 本）より多い数です/)).toBeInTheDocument();
  await userEvent.click(screen.getByRole("button", { name: "確かめたので登録する" }));
  expect(await screen.findByText("醤油 3 本のロスを登録しました。")).toBeInTheDocument();
  const [first, second] = sent(calls);
  expect(first).toMatchObject({ stock_location_item_id: 1, quantity: "3", reason_code_id: 70, acknowledged: [] });
  expect(second).toEqual({ ...first, acknowledged: ["exceeds_stock"] });
});

test("数を変えたら、前の確認は使わない", async () => {
  const warning = apiError(422, "confirmation_required", "確かめてください。", [{ code: "already_counted" }]);
  const calls = stubApi({ ...replies, [LOSS]: warning });
  renderInSession(<LossScreen />);
  await fill();
  await userEvent.click(screen.getByRole("button", { name: "ロスを登録" }));
  expect(await screen.findByText(/今日の在庫チェックで、もう数えています/)).toBeInTheDocument();
  await userEvent.click(screen.getByRole("button", { name: "減った数を1増やす" }));
  await userEvent.click(screen.getByRole("button", { name: "ロスを登録" }));
  await waitFor(() => expect(sent(calls)).toHaveLength(2));
  expect(sent(calls)[1]).toMatchObject({ quantity: "4", acknowledged: [] });
});

test("在庫照会から来たときは、場所と商品が選んである", async () => {
  stubApi(replies);
  renderInSession(<LossScreen placementId={2} />);
  expect(await screen.findByLabelText(/商品/)).toHaveDisplayValue("鯛");
  expect(screen.getByLabelText(/場所/)).toHaveDisplayValue("板場");
});
