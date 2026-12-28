import { fetchPending, type Named } from "@/features/daily/api";
import { fetchCodeValues } from "@/features/daily/code-values";
import { api } from "@/lib/api/client";
import { inChunks } from "@/lib/api/in-chunks";

export type ReceiptLine = {
  id: number; supplier_item_id: number; planned_quantity: string; received_quantity: string; diff_code_id: number | null; unit_price: string;
  item: Named; unit: string; stock_location: Named;
};
export type Receipt = { id: number; purchase_order_id: number | null; status: "sorting" | "completed"; lock_version: number; supplier: Named; lines: ReceiptLine[] };
export type SentLine = Pick<ReceiptLine, "id" | "received_quantity" | "diff_code_id" | "unit_price">;
type ReceiptBody = { receipt: Receipt };
export type SortingPlace = { name: string; lines: { item: string; quantity: string; unit: string; supplier: string; from_unchecked: boolean }[] };

const fetchReceipt = async (id: number) => (await api<ReceiptBody>(`/receipts/${id}`)).receipt;

// 開いた途中の検品は、発注書と検品の両方で残りに出る。1件にまとめる
export async function fetchDeliveries() {
  const pending = await fetchPending();
  const receipts = await Promise.all(pending.filter((it) => it.type === "receipt").map(async (it) => ({ ...it, orderId: (await fetchReceipt(it.id)).purchase_order_id })));
  const opened = new Set(receipts.map((it) => it.orderId));
  return { receipts, orders: pending.filter((it) => it.type === "purchase_order" && !opened.has(it.id)) };
}
export async function fetchReceiptPage(id: number) {
  const [receipt, reasons] = await Promise.all([fetchReceipt(id), fetchCodeValues("RECEIPT_DIFF")]);
  return { receipt, reasons };
}
export const openReceipt = async (orderId: number) => (await api<ReceiptBody>("/receipts", { method: "POST", body: { purchase_order_id: orderId } })).receipt;
export const saveReceipt = (receipt: Receipt, lines: SentLine[]) =>
  inChunks(lines, receipt, async ({ id, lock_version }, part) => (await api<ReceiptBody>(`/receipts/${id}`, { method: "PATCH", body: { lock_version, lines: part } })).receipt);
export const completeReceipt = ({ id, lock_version }: Receipt) => api<ReceiptBody>(`/receipts/${id}/complete`, { method: "POST", body: { lock_version } });
export const fetchShortage = async (id: number, supplierItemId: number, received: string) =>
  (await api<{ lines: { id: number; received_quantity: string }[] }>(`/receipts/${id}/shortage?${new URLSearchParams({ supplier_item_id: String(supplierItemId), received_quantity: received })}`)).lines;

export async function fetchSorting(date: string) {
  const day = date || (await api<{ business_date: string }>("/purchase_order_proposal")).business_date;
  return { date: day, places: (await api<{ stock_locations: SortingPlace[] }>(`/sorting_sheet?delivery_date=${day}`)).stock_locations };
}
