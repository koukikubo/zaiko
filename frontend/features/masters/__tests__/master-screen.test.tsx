import { screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { expect, test, vi } from "vitest";
import { apiError, renderInSession, staff, stubApi } from "@/test/session";
import { masters } from "../definitions";
import { MasterScreen } from "../master-screen";

const router = { replace: vi.fn() };
vi.mock("next/navigation", () => ({ useRouter: () => router }));

const fish = { id: 41, parent_id: null, name: "魚", sort_order: 1, active: true };
const tai = { id: 31, code: "00001", name: "鯛", name_kana: "たい", item_category_id: 42, base_unit_code_id: 90, key_item: true, active: true, lock_version: 6 };
const replies = {
  "GET /items?page=1": { items: [tai, { ...tai, id: 32, name: "醤油", name_kana: "しょうゆ", key_item: false }] },
  "GET /item_categories?include_inactive=true&page=1": { item_categories: [fish, { ...fish, id: 42, parent_id: 41, name: "鮮魚" }] },
  "GET /code_types?page=1": { code_types: [{ id: 8, code: "UNIT" }] },
  "GET /code_types/8/code_values?include_inactive=true&page=1": { code_values: [{ id: 90, name: "kg", active: true }, { id: 91, name: "旧単位", active: false }] },
};
const open = async (more = {}, operator?: typeof staff) => {
  const calls = stubApi({ ...replies, ...more }, operator);
  renderInSession(<MasterScreen master={masters.items} />);
  await screen.findByText("鯛");
  return calls;
};

test("ID ではなく名前で並べ、よみがなで絞れる", async () => {
  await open();
  expect(within(screen.getByRole("row", { name: /鯛/ })).getByText("魚 › 鮮魚")).toBeInTheDocument();
  await userEvent.type(screen.getByLabelText("名前・よみがなで探す"), "しょう");
  expect(screen.queryByText("鯛")).not.toBeInTheDocument();
  expect(screen.getByText("醤油")).toBeInTheDocument();
});

test("直すときは、開いたときの版も送る", async () => {
  const calls = await open({ "PATCH /items/31": { item: tai } });
  await userEvent.click(screen.getByRole("button", { name: "鯛を直す" }));
  const name = screen.getByLabelText(/商品名/);
  await userEvent.clear(name);
  await userEvent.type(name, "真鯛");
  await userEvent.click(screen.getByRole("button", { name: "保存" }));
  await waitFor(() => expect(calls.find((it) => it.key === "PATCH /items/31")?.body).toEqual({
    name: "真鯛", name_kana: "たい", item_category_id: 42, base_unit_code_id: 90, key_item: true, active: true, lock_version: 6,
  }));
  await waitFor(() => expect(screen.queryByRole("button", { name: "保存" })).not.toBeInTheDocument());
});

test("新しく登録するときは、無効の選択肢を出さない", async () => {
  const calls = await open({ "POST /items": { item: tai } });
  await userEvent.click(screen.getByRole("button", { name: "商品を追加" }));
  expect(screen.queryByRole("option", { name: /旧単位/ })).not.toBeInTheDocument();
  await userEvent.type(screen.getByLabelText(/商品名/), "鯵");
  await userEvent.type(screen.getByLabelText(/よみがな ※/), "あじ");
  await userEvent.selectOptions(screen.getByLabelText(/カテゴリ/), "魚 › 鮮魚");
  await userEvent.selectOptions(screen.getByLabelText(/在庫単位/), "kg");
  await userEvent.click(screen.getByRole("button", { name: "保存" }));
  await waitFor(() => expect(calls.find((it) => it.key === "POST /items")?.body).toEqual({
    name: "鯵", name_kana: "あじ", item_category_id: 42, base_unit_code_id: 90, key_item: false, active: true,
  }));
});

test("保存できなければ、理由を出して入力を残す", async () => {
  await open({ "PATCH /items/31": apiError(422, "validation_failed", "入力内容を確認してください。", [{ field: "base_unit", code: "in_use" }]) });
  await userEvent.click(screen.getByRole("button", { name: "鯛を直す" }));
  await userEvent.click(screen.getByRole("button", { name: "保存" }));
  expect(await screen.findByRole("alert")).toHaveTextContent("在庫単位: 使った後は変えられません");
  expect(screen.getByLabelText(/商品名/)).toHaveValue("鯛");
});

test("管理者でなければ、見るだけにする", async () => {
  await open({}, staff);
  expect(screen.queryByRole("button", { name: "商品を追加" })).not.toBeInTheDocument();
  expect(screen.queryByRole("button", { name: "鯛を直す" })).not.toBeInTheDocument();
  expect(screen.getByText(/変更できるのは管理者だけ/)).toBeInTheDocument();
});

test("登録の返事が届かなければ、二重に登録しないよう一覧の確認を促す", async () => {
  await open({ "POST /items": () => { throw new Error("offline"); } });
  await userEvent.click(screen.getByRole("button", { name: "商品を追加" }));
  await userEvent.type(screen.getByLabelText(/商品名/), "鯵");
  await userEvent.type(screen.getByLabelText(/よみがな ※/), "あじ");
  await userEvent.selectOptions(screen.getByLabelText(/カテゴリ/), "魚 › 鮮魚");
  await userEvent.selectOptions(screen.getByLabelText(/在庫単位/), "kg");
  await userEvent.click(screen.getByRole("button", { name: "保存" }));
  expect(await screen.findByText(/すでに登録できていることがあります/)).toBeInTheDocument();
});
