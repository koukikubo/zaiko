import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { formatDateTime } from "@/lib/date";
import { formatQuantity } from "@/lib/quantity";
import { ENTRY_TYPES, type Entry, isCorrectable } from "./api";

const cell = "border-b border-line px-2.5 py-2.5 text-left whitespace-nowrap";
const signed = (value: string) => `${Number(value) > 0 ? "+" : ""}${formatQuantity(value)}`;

export function LedgerTable({ entries, canCorrect, onCorrect }: { entries: Entry[]; canCorrect: boolean; onCorrect: (entry: Entry) => void }) {
  return (
    <div className="overflow-x-auto rounded-lg border border-line bg-white">
      <table className="w-full border-separate border-spacing-0 text-[15px]">
        <thead className="bg-side text-sm">
          <tr>{["営業日", "商品", "場所", "種類", "増減", "理由", "記録した人", "操作"].map((it) => <th key={it} scope="col" className={cell}>{it}</th>)}</tr>
        </thead>
        <tbody>
          {entries.map((it) => (
            <tr key={it.id}>
              <td className={cell}>{it.business_date}</td>
              <td className={`${cell} font-bold`}>{it.item.name}</td>
              <td className={cell}>{it.stock_location.name}</td>
              <td className={cell}>{ENTRY_TYPES[it.entry_type] ?? it.entry_type}</td>
              <td className={`${cell} text-right`}>{signed(it.quantity)}</td>
              <td className={cell}>{it.reason ?? "—"}</td>
              <td className={cell}>{it.recorded_by.name}<span className="ml-2 text-sm text-sub">{formatDateTime(it.created_at)}</span></td>
              <td className={cell}>
                {it.corrected && <Badge tone="muted">訂正済み</Badge>}
                {canCorrect && isCorrectable(it) && <Button variant="outline" className="min-h-11 px-4" aria-label={`${it.item.name}（${it.stock_location.name}）の${ENTRY_TYPES[it.entry_type]}を訂正する`} onClick={() => onCorrect(it)}>訂正</Button>}
              </td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}
