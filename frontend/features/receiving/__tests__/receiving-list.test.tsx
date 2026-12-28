import { screen, waitFor } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { expect, test, vi } from "vitest";
import { renderInSession, stubApi } from "@/test/session";
import { ReceivingList } from "../receiving-list";

const router = { replace: vi.fn(), push: vi.fn() };
vi.mock("next/navigation", () => ({ useRouter: () => router }));

test("開いた途中の検品と、その発注書を1件にまとめ、まだの物は開いて進む", async () => {
  const calls = stubApi({
    "GET /receipts/pending": { pending: [
      { type: "purchase_order", id: 3, supplier_name: "魚辰" }, { type: "purchase_order", id: 4, supplier_name: "八百吉" }, { type: "receipt", id: 8, supplier_name: "魚辰" },
    ] },
    "GET /receipts/8": { receipt: { id: 8, purchase_order_id: 3 } },
    "POST /receipts": { receipt: { id: 12 } },
  });
  renderInSession(<ReceivingList />);
  expect(await screen.findByRole("link", { name: "魚辰の仕分けを続ける" })).toHaveAttribute("href", "/receiving/8");
  expect(screen.queryByRole("button", { name: /魚辰/ })).not.toBeInTheDocument();
  await userEvent.click(screen.getByRole("button", { name: "八百吉の納品を確かめる" }));
  await waitFor(() => expect(router.push).toHaveBeenCalledWith("/receiving/12"));
  expect(calls.at(-1)?.body).toEqual({ purchase_order_id: 4 });
});

test("残りがなければ、在庫チェックへ進めることを伝える", async () => {
  stubApi({ "GET /receipts/pending": { pending: [] } });
  renderInSession(<ReceivingList />);
  expect(await screen.findByText(/仕分けを待っている納品はありません/)).toBeInTheDocument();
});
