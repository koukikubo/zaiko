import { fetchLocations, type Named } from "@/features/daily/api";
import { fetchCodeValues } from "@/features/daily/code-values";
import { api } from "@/lib/api/client";
import { fetchAll } from "@/lib/api/fetch-all";

export type Product = { supplierItemId: number; supplierId: number; name: string; unit: string; places: Named[] };
export type OffOrderLine = { supplierItemId: string; placementId: string; quantity: string };

// 仕入先ごとの商品と、入れられる場所。places の id は置き場所（stock_location_items）の番号
export async function fetchOffOrderPage() {
  const [suppliers, supplierItems, items, placements, locations, units] = await Promise.all([
    fetchAll<Named>("suppliers"), fetchAll<{ id: number; supplier_id: number; item_id: number }>("supplier_items"), fetchAll<Named & { base_unit_code_id: number }>("items"),
    fetchAll<{ id: number; item_id: number; stock_location_id: number }>("stock_location_items"), fetchLocations(), fetchCodeValues("UNIT", true),
  ]);
  const placesOf = (itemId: number) => placements.filter((it) => it.item_id === itemId).flatMap((it) => {
    const location = locations.find((found) => found.id === it.stock_location_id);
    return location ? [{ id: it.id, name: location.name }] : [];
  });
  const products = supplierItems.flatMap((it): Product[] => {
    const item = items.find((found) => found.id === it.item_id); // 無効にした商品は出さない
    return item ? [{ supplierItemId: it.id, supplierId: it.supplier_id, name: item.name, unit: units.find((unit) => unit.id === item.base_unit_code_id)?.name ?? "", places: placesOf(item.id) }] : [];
  });
  return { suppliers, products };
}

// 単価は送らない。マスタにない単価は、次の仕分けの画面で入れる
export const createOffOrder = async (supplierId: number, key: string, lines: OffOrderLine[]) =>
  (await api<{ receipt: { id: number } }>("/receipts/off_order", {
    method: "POST",
    body: {
      supplier_id: supplierId, idempotency_key: key,
      lines: lines.map((it) => ({ supplier_item_id: Number(it.supplierItemId), stock_location_item_id: Number(it.placementId), received_quantity: it.quantity, unit_price: null })),
    },
  })).receipt;
