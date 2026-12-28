import { screen, waitFor } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { expect, test, vi } from "vitest";
import { renderInSession, stubApi } from "@/test/session";
import { masters } from "../definitions";
import { MasterScreen } from "../master-screen";

const router = { replace: vi.fn() };
vi.mock("next/navigation", () => ({ useRouter: () => router }));
const row = { id: 51, supplier_id: 5, item_id: 31, purchase_unit_code_id: 90, units_per_purchase: "1.0", unit_price: "3200.0", is_primary: false, active: true, lock_version: 2 };

test("商品を決めて開くと、その商品の分だけを出し、通常の仕入先を切り替えられる", async () => {
  const calls = stubApi({
    "GET /supplier_items?item_id=31&page=1": { supplier_items: [row] },
    "GET /suppliers?include_inactive=true&page=1": { suppliers: [{ id: 5, name: "魚辰", active: true }] },
    "GET /items?include_inactive=true&page=1": { items: [{ id: 31, name: "鯛", active: true }] },
    "GET /code_types?page=1": { code_types: [{ id: 8, code: "UNIT" }] },
    "GET /code_types/8/code_values?include_inactive=true&page=1": { code_values: [{ id: 90, name: "kg", active: true }] },
    "POST /supplier_items/51/make_primary": { supplier_item: row },
  });
  renderInSession(<MasterScreen master={masters["supplier-items"]} fixed={{ item_id: 31 }} />);
  await userEvent.click(await screen.findByRole("button", { name: "魚辰を直す" }));
  expect(screen.queryByLabelText(/^商品/)).not.toBeInTheDocument();
  expect(screen.getByLabelText(/仕入先/)).toBeDisabled();
  await userEvent.click(screen.getByRole("button", { name: "通常の仕入先にする" }));
  await waitFor(() => expect(calls.find((it) => it.key.startsWith("POST"))?.body).toEqual({ lock_version: 2 }));
});
