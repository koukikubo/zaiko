import { screen } from "@testing-library/react";
import { expect, test, vi } from "vitest";
import { renderInSession, stubApi } from "@/test/session";
import { HomeScreen } from "../home-screen";

const router = { replace: vi.fn() };
vi.mock("next/navigation", () => ({ useRouter: () => router }));
const base = {
  "GET /stock_locations?page=1": { stock_locations: [{ id: 1, name: "煮方" }, { id: 2, name: "本在庫" }], next_page: null },
  "GET /inventory_counts": { inventory_counts: [{ id: 9, stock_location_id: 1, status: "confirmed" }] },
};

test("仕分けが残っていれば強く知らせ、在庫チェックへは進ませない", async () => {
  stubApi({ ...base, "GET /receipts/pending": { pending: [{ type: "purchase_order", id: 3, supplier_name: "魚辰" }] } });
  renderInSession(<HomeScreen />);
  expect(await screen.findByRole("alert")).toHaveTextContent("朝の仕分けが終わっていません");
  expect(screen.getByRole("alert")).toHaveTextContent("魚辰");
  expect(screen.queryByRole("link", { name: /チェック/ })).not.toBeInTheDocument();
});

test("仕分けが済んでいれば、在庫チェックの進み具合を出す", async () => {
  stubApi({ ...base, "GET /receipts/pending": { pending: [] } });
  renderInSession(<HomeScreen />);
  expect(await screen.findByText("2か所のうち 1 か所が確認済み")).toBeInTheDocument();
  expect(screen.getByRole("link", { name: "チェックを続ける" })).toHaveAttribute("href", "/night");
  expect(screen.queryByRole("alert")).not.toBeInTheDocument();
});
