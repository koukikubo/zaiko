import { api } from "@/lib/api/client";
import { fetchAll } from "@/lib/api/fetch-all";

// 毎日の流れ（在庫チェック・発注・仕分け）の画面で共通に読むもの
export type Named = { id: number; name: string };
export type StockLocation = Named & { is_main_stock: boolean };
export type Pending = { type: "purchase_order" | "receipt"; id: number; supplier_name: string };
export type CountSummary = { id: number; stock_location_id: number; status: "draft" | "confirmed"; lock_version: number };

export const fetchPending = async () => (await api<{ pending: Pending[] }>("/receipts/pending")).pending;
export const fetchCounts = async () => (await api<{ inventory_counts: CountSummary[] }>("/inventory_counts")).inventory_counts;
export const fetchLocations = () => fetchAll<StockLocation>("stock_locations");
export async function fetchDaily() {
  const [pending, counts, locations] = await Promise.all([fetchPending(), fetchCounts(), fetchLocations()]);
  const status = (id: number) => counts.find((it) => it.stock_location_id === id)?.status;
  return { pending, counts, locations: locations.map((it) => ({ ...it, status: status(it.id) })) };
}
export const supplierNames = (pending: Pending[]) => [...new Set(pending.map((it) => it.supplier_name))].join("・");
