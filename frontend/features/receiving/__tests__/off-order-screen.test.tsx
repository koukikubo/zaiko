import { screen, waitFor } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { expect, test, vi } from "vitest";
import { apiError, renderInSession, stubApi } from "@/test/session";
import { OffOrderScreen } from "../off-order-screen";

const router = { replace: vi.fn(), push: vi.fn() };
vi.mock("next/navigation", () => ({ useRouter: () => router }));

const OFF = "POST /receipts/off_order";
const replies = {
  "GET /suppliers?page=1": { suppliers: [{ id: 5, name: "魚辰" }, { id: 6, name: "丸八醤油店" }] },
  "GET /supplier_items?page=1": { supplier_items: [{ id: 51, supplier_id: 5, item_id: 31 }, { id: 61, supplier_id: 6, item_id: 32 }, { id: 62, supplier_id: 6, item_id: 33 }] },
  "GET /items?page=1": { items: [{ id: 31, name: "鯛", base_unit_code_id: 1 }, { id: 32, name: "醤油", base_unit_code_id: 2 }, { id: 33, name: "酢", base_unit_code_id: 2 }] },
  "GET /stock_location_items?page=1": { stock_location_items: [{ id: 1, item_id: 31, stock_location_id: 2 }, { id: 2, item_id: 31, stock_location_id: 3 }, { id: 3, item_id: 32, stock_location_id: 2 }] },
  "GET /stock_locations?page=1": { stock_locations: [{ id: 2, name: "倉庫" }, { id: 3, name: "板場" }] },
  "GET /code_types?page=1": { code_types: [{ id: 7, code: "UNIT" }] },
  "GET /code_types/7/code_values?include_inactive=true&page=1": { code_values: [{ id: 1, name: "kg" }, { id: 2, name: "本" }] },
};

test("仕入先の商品だけを選べ、つながらなかったときも同じ番号で送り直す", async () => {
  let tries = 0;
  const calls = stubApi({ ...replies, [OFF]: () => (++tries === 1 ? apiError(503, "timeout") : { receipt: { id: 12 } }) });
  renderInSession(<OffOrderScreen />);
  await userEvent.selectOptions(await screen.findByLabelText(/仕入先/), "魚辰");
  expect(screen.queryByRole("option", { name: "醤油" })).not.toBeInTheDocument();
  await userEvent.selectOptions(screen.getByLabelText("1品目の商品"), "鯛");
  await userEvent.selectOptions(screen.getByLabelText("1品目を入れる場所"), "板場");
  await userEvent.type(screen.getByRole("textbox", { name: "1品目の届いた数" }), "1.5");
  await userEvent.click(screen.getByRole("button", { name: "仕分けに進む" }));
  expect(await screen.findByRole("alert")).toBeInTheDocument();
  await userEvent.click(screen.getByRole("button", { name: "仕分けに進む" }));
  await waitFor(() => expect(router.push).toHaveBeenCalledWith("/receiving/12"));
  const [first, second] = calls.filter((it) => it.key === OFF).map((it) => it.body);
  expect(first).toMatchObject({ supplier_id: 5, lines: [{ supplier_item_id: 51, stock_location_item_id: 2, received_quantity: "1.5", unit_price: null }] });
  expect(second).toEqual(first);
});

test("商品を足す・消すことができ、置き場所のない商品は選べない", async () => {
  stubApi(replies);
  renderInSession(<OffOrderScreen />);
  await userEvent.selectOptions(await screen.findByLabelText(/仕入先/), "丸八醤油店");
  expect(screen.getByRole("option", { name: "酢（置き場所がありません）" })).toBeDisabled();
  await userEvent.click(screen.getByRole("button", { name: "商品を足す" }));
  expect(screen.getByLabelText("2品目の商品")).toBeInTheDocument();
  await userEvent.click(screen.getByRole("button", { name: "2品目を消す" }));
  expect(screen.queryByLabelText("2品目の商品")).not.toBeInTheDocument();
  expect(screen.queryByRole("button", { name: "1品目を消す" })).not.toBeInTheDocument();
});
