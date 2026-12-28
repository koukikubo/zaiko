import { render, screen } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { expect, test, vi } from "vitest";
import { ApiError } from "@/lib/api/client";
import { ErrorNotice } from "../error-notice";

test("ほかの人が先に変えていたら、読み込み直すボタンを出す", async () => {
  const reload = vi.fn();
  render(<ErrorNotice error={new ApiError(409, "stale_object", "ほかの人が先に変更しました。")} onReload={reload} />);
  await userEvent.click(screen.getByRole("button", { name: "読み込み直す" }));
  expect(reload).toHaveBeenCalled();
});

test("入力のまちがいは、どの項目の何が違うかを出す", () => {
  const details = [{ field: "name", code: "taken" }, { field: "counted_quantity", code: "too_many_decimals" }];
  render(<ErrorNotice error={new ApiError(422, "validation_failed", "入力内容を確認してください。", details)} />);
  expect(screen.getByRole("alert")).toHaveTextContent("名前: すでに使われています");
  expect(screen.getByRole("alert")).toHaveTextContent("残り: 小数の桁が多すぎます");
});

test("残っている納品があれば、仕入先の名前を出す", () => {
  const details = [{ type: "purchase_order", id: 1, supplier_name: "魚辰" }];
  render(<ErrorNotice error={new ApiError(422, "precondition_failed", "先に済ませる作業があります。", details)} />);
  expect(screen.getByRole("alert")).toHaveTextContent("魚辰");
});
