import { screen } from "@testing-library/react";
import { expect, test, vi } from "vitest";
import { renderInSession, stubApi } from "@/test/session";
import { SortingScreen } from "../sorting-screen";

const router = { replace: vi.fn() };
vi.mock("next/navigation", () => ({ useRouter: () => router }));

test("今日届く分を置き場所ごとに出し、印刷用の PDF を開ける", async () => {
  stubApi({
    "GET /purchase_order_proposal": { business_date: "2026-12-28" },
    "GET /sorting_sheet?delivery_date=2026-12-28": { stock_locations: [{ name: "煮方", lines: [{ item: "醤油", quantity: "2.0", unit: "本", supplier: "丸八", from_unchecked: true }] }] },
  });
  renderInSession(<SortingScreen />);
  expect(await screen.findByRole("heading", { name: "煮方（1品）" })).toBeInTheDocument();
  expect(screen.getByRole("checkbox", { name: "醤油 2 本 （未確認）" })).toBeInTheDocument();
  expect(screen.getByRole("link", { name: "印刷する（PDF）" })).toHaveAttribute("href", "/api/v1/sorting_sheet.pdf?delivery_date=2026-12-28");
});
