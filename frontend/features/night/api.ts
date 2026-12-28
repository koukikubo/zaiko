import { api } from "@/lib/api/client";
import { fetchAll } from "@/lib/api/fetch-all";
import { inChunks } from "@/lib/api/in-chunks";
import { type CountSummary, fetchDaily, type Named } from "@/features/daily/api";

export type CountLine = { id: number; stock_location_item_id: number; book_quantity: string; counted_quantity: string | null; item: Named; unit: string; decimal_places: number };
export type Count = CountSummary & { lines: CountLine[] };
type CountBody = { inventory_count: Count };
type SentLine = { id: number; counted_quantity: string | null };

export const startCount = async (locationId: number) =>
  (await api<CountBody>("/inventory_counts", { method: "POST", body: { stock_location_id: locationId } })).inventory_count;
export const saveCount = (count: Count, lines: SentLine[]) =>
  inChunks(lines, count, async ({ id, lock_version }, part) => (await api<CountBody>(`/inventory_counts/${id}`, { method: "PATCH", body: { lock_version, lines: part } })).inventory_count);
export const confirmCount = async ({ id, lock_version }: Count) =>
  (await api<CountBody>(`/inventory_counts/${id}/confirm`, { method: "POST", body: { lock_version } })).inventory_count;

// 1か所分。定数は在庫照会にあるので、合わせて読む
export async function fetchCountPage(locationId: number) {
  const [daily, stocks] = await Promise.all([
    fetchDaily(),
    fetchAll<{ stock_location_item_id: number; par_quantity: string }>("stocks", { stock_location_id: locationId }),
  ]);
  const found = daily.counts.find((it) => it.stock_location_id === locationId);
  const count = found ? (await api<CountBody>(`/inventory_counts/${found.id}`)).inventory_count : null;
  return { ...daily, count, pars: new Map(stocks.map((it) => [it.stock_location_item_id, it.par_quantity])) };
}
