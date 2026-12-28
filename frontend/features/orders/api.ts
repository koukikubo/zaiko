import { fetchDaily, type Named, type StockLocation } from "@/features/daily/api";
import { fetchCodeValues } from "@/features/daily/code-values";
import { api } from "@/lib/api/client";
import { fetchAll } from "@/lib/api/fetch-all";
import { formatQuantity } from "@/lib/quantity";
import { type Slot } from "./allocate";

export type Order = { id: number; business_date: string; sequence: number; delivery_date: string; status: string; supplier: Named };
type PlacedSlot = Slot & { place: string };
// proposed は最初の振り分け。発注数を打ち直しても、ここから計算し直す
export type OrderLine = {
  supplierItemId: number; supplier: Named; item: Named; unit: string; unitsPerPurchase: string; masterPrice: string;
  price: string; quantity: string; slots: PlacedSlot[]; proposed: PlacedSlot[]; added: boolean;
};
export type Candidate = Omit<OrderLine, "price" | "quantity" | "proposed" | "added"> & { kana: string };

type Proposal = {
  business_date: string; delivery_date: string; items_without_supplier: Named[];
  lines: { supplier_item_id: number; quantity: string; allocations: { stock_location_item_id: number; planned_quantity: string }[] }[];
};
type Placement = { id: number; item_id: number; stock_location_id: number; allocation_order: number };
type SupplierItem = { id: number; supplier_id: number; item_id: number; purchase_unit_code_id: number; units_per_purchase: string; unit_price: string };

export async function fetchOrderPage() {
  // 発注書を先に読む。後に読むと、間に出た注文が発注案に入らないまま「知っている発注書」になり、二重に頼んでしまう
  const orders = await fetchAll<Order>("purchase_orders");
  const [daily, proposal, placements, items, suppliers, supplierItems, units] = await Promise.all([
    fetchDaily(), api<Proposal>("/purchase_order_proposal"), fetchAll<Placement>("stock_location_items"),
    fetchAll<Named & { name_kana: string }>("items"), fetchAll<Named>("suppliers"), fetchAll<SupplierItem>("supplier_items"),
    fetchCodeValues("UNIT"),
  ]);
  const candidates = supplierItems.flatMap((it): Candidate[] => {
    const item = items.find((found) => found.id === it.item_id);
    const supplier = suppliers.find((found) => found.id === it.supplier_id);
    if (!item || !supplier) return []; // 無効にした商品・仕入先
    return [{
      supplierItemId: it.id, supplier, item, kana: item.name_kana, unit: units.find((unit) => unit.id === it.purchase_unit_code_id)?.name ?? "",
      unitsPerPurchase: it.units_per_purchase, masterPrice: it.unit_price, slots: slotsOf(item.id, placements, daily.locations),
    }];
  });
  const lines = proposal.lines.flatMap((line): OrderLine[] => {
    const found = candidates.find((it) => it.supplierItemId === line.supplier_item_id);
    if (!found) return [];
    const planned = new Map(line.allocations.map((it) => [it.stock_location_item_id, it.planned_quantity]));
    const slots = found.slots.map((it) => ({ ...it, planned: planned.get(it.id) ?? "0" }));
    return [{ ...found, price: "", quantity: line.quantity, added: false, slots, proposed: slots }];
  });
  const tonight = orders.filter((it) => it.business_date === proposal.business_date && it.status !== "cancelled");
  return { ...daily, proposal, candidates, lines, tonight };
}

function slotsOf(itemId: number, placements: Placement[], locations: StockLocation[]) {
  return placements.filter((it) => it.item_id === itemId).flatMap((it) => {
    const location = locations.find((found) => found.id === it.stock_location_id);
    return location ? [{ id: it.id, planned: "0", order: it.allocation_order, main: location.is_main_stock, place: location.name }] : [];
  });
}

export const issueOrders = (lines: OrderLine[], knownOrderIds: number[]) =>
  api<{ purchase_orders: Order[] }>("/purchase_orders", {
    method: "POST",
    body: {
      known_order_ids: knownOrderIds,
      lines: lines.filter((it) => Number(it.quantity) > 0).map((it) => ({
        supplier_item_id: it.supplierItemId, quantity: formatQuantity(it.quantity), unit_price: it.price || null,
        allocations: it.slots.filter((slot) => Number(slot.planned) > 0).map((slot) => ({ stock_location_item_id: slot.id, planned_quantity: formatQuantity(slot.planned) })),
      })),
    },
  });
export const cancelOrder = (id: number) => api(`/purchase_orders/${id}/cancel`, { method: "POST" });
