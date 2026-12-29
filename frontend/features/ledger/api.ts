import type { Named } from "@/features/daily/api";
import { api } from "@/lib/api/client";

export type Entry = {
  id: number; business_date: string; entry_type: string; quantity: string; created_at: string;
  item: Named; stock_location: Named; recorded_by: Named; reason: string | null; corrected: boolean;
};
export type Filter = { item_id: string; stock_location_id: string; entry_type: string; business_date: string };
export type Loss = { stock_location_item_id: number; quantity: string; reason_code_id: number; operation_id: string; acknowledged: string[] };
export type Correction = { correct_quantity: string; reason_code_id: number };

export const ENTRY_TYPES: Record<string, string> = {
  receive: "仕入", return: "返品", nightly_count: "在庫チェックの差", loss: "ロス", transfer_out: "移動（出）", transfer_in: "移動（入）", adjust: "訂正後", reversal: "打ち消し",
};
// 打ち消した行と移動の行は、1行だけ直すと合計が狂うので、サーバーが断る
export const isCorrectable = (it: Entry) => !it.corrected && ["receive", "return", "nightly_count", "loss", "adjust"].includes(it.entry_type);

// 出入りの記録はたまり続けるので、100件ずつ読む
export function fetchEntries(filter: Filter, page: number) {
  const query = new URLSearchParams(Object.entries(filter).filter(([, value]) => value !== ""));
  query.set("page", String(page));
  return api<{ inventory_ledger_entries: Entry[]; next_page: number | null }>(`/inventory_ledger_entries?${query}`);
}
export const recordLoss = async (body: Loss) =>
  (await api<{ inventory_ledger_entry: Entry }>("/inventory_ledger_entries/record_loss", { method: "POST", body })).inventory_ledger_entry;
export const correctEntry = (id: number, body: Correction) => api(`/inventory_ledger_entries/${id}/correct`, { method: "POST", body });
