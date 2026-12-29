import type { Named } from "@/features/daily/api";
import { fetchAll } from "@/lib/api/fetch-all";

export type Stock = {
  stock_location_item_id: number; item: Named; unit: string; stock_location: Named;
  par_quantity: string; quantity: string; difference: string; last_counted_at: string | null;
};

export const fetchStocks = (filter: { q?: string; stock_location_id?: string } = {}) => fetchAll<Stock>("stocks", filter);
