import { screen } from "@testing-library/react";
import { expect, test, vi } from "vitest";
import { renderInSession, stubApi } from "@/test/session";
import { NightOverview } from "../night-overview";

const router = { replace: vi.fn(), push: vi.fn() };
vi.mock("next/navigation", () => ({ useRouter: () => router }));
const base = {
  "GET /stock_locations?page=1": { stock_locations: [{ id: 1, name: "煮方" }, { id: 2, name: "本在庫" }] },
  "GET /inventory_counts": { inventory_counts: [{ id: 9, stock_location_id: 1, status: "confirmed" }] },
};

test("場所ごとの進み具合を出し、選んだ場所を開ける", async () => {
  stubApi({ ...base, "GET /receipts/pending": { pending: [] } });
  renderInSession(<NightOverview />);
  expect(await screen.findByRole("link", { name: "煮方 確認済み" })).toBeInTheDocument();
  expect(screen.getByRole("link", { name: "本在庫 未確認" })).toHaveAttribute("href", "/night/2");
});

test("仕分けが残っていれば、理由を出して始めさせない", async () => {
  stubApi({ ...base, "GET /receipts/pending": { pending: [{ type: "receipt", id: 3, supplier_name: "魚辰" }] } });
  renderInSession(<NightOverview />);
  expect(await screen.findByRole("alert")).toHaveTextContent("先に朝の仕分けを終えてください");
  expect(screen.queryByRole("link", { name: /本在庫/ })).not.toBeInTheDocument();
});
