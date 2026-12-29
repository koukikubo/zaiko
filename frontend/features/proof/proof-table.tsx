import { formatDateTime } from "@/lib/date";
import { formatQuantity } from "@/lib/quantity";

export type ProofRow = {
  business_date: string; entered_at: string; slip: string; number: number; operation: string; staff: string | null;
  item: string; place: string | null; before: string | null; after: string | null; unit: string; reason: string | null;
};
const cell = "border-b border-line px-2.5 py-2 text-left whitespace-nowrap";
const COLUMNS = ["伝票日付", "入力日時", "伝票", "番号", "操作", "入力者", "商品", "場所", "前", "後", "単位", "理由"];

export function ProofTable({ rows }: { rows: ProofRow[] }) {
  return (
    <div className="overflow-x-auto rounded-lg border border-line bg-white">
      <table className="w-full border-separate border-spacing-0 text-sm">
        <thead className="bg-side"><tr>{COLUMNS.map((it) => <th key={it} scope="col" className={cell}>{it}</th>)}</tr></thead>
        <tbody>
          {rows.map((it, index) => (
            <tr key={index}>
              {[it.business_date, formatDateTime(it.entered_at), it.slip, it.number, it.operation, it.staff ?? "—", it.item, it.place ?? "—", formatQuantity(it.before), formatQuantity(it.after), it.unit, it.reason ?? "—"]
                .map((value, column) => <td key={COLUMNS[column]} className={cell}>{value}</td>)}
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}
