import Link from "next/link";
import { Badge } from "@/components/ui/badge";
import { formatDateTime } from "@/lib/date";
import { formatQuantity, minus } from "@/lib/quantity";
import type { Stock } from "./api";

const cell = "border-b border-line px-2.5 py-2.5 text-left whitespace-nowrap";
const number = `${cell} text-right`;
const link = "inline-flex min-h-11 items-center font-bold text-primary underline";

export function StockTable({ stocks }: { stocks: Stock[] }) {
  return (
    <div className="overflow-x-auto rounded-lg border border-line bg-white">
      <table className="w-full border-separate border-spacing-0 text-[15px]">
        <thead className="bg-side text-sm">
          <tr>
            <th scope="col" className={cell}>商品</th><th scope="col" className={cell}>場所</th><th scope="col" className={number}>今の数</th><th scope="col" className={number}>定数</th>
            <th scope="col" className={cell}>過不足</th><th scope="col" className={cell}>最後に数えた</th><th scope="col" className={cell}>操作</th>
          </tr>
        </thead>
        <tbody>
          {stocks.map((it) => {
            const name = `${it.item.name}（${it.stock_location.name}）`;
            return (
              <tr key={it.stock_location_item_id}>
                <td className={`${cell} font-bold`}>{it.item.name}</td>
                <td className={cell}>{it.stock_location.name}</td>
                <td className={number}><b>{formatQuantity(it.quantity)}</b> {it.unit}</td>
                <td className={number}>{formatQuantity(it.par_quantity)}</td>
                <td className={cell}><Difference value={it.difference} /></td>
                <td className={cell}>{it.last_counted_at ? formatDateTime(it.last_counted_at) : "まだ"}</td>
                <td className={cell}>
                  <div className="flex gap-4">
                    <Link href={`/ledger?item=${it.item.id}&location=${it.stock_location.id}`} aria-label={`${name}の出入りを見る`} className={link}>出入り</Link>
                    <Link href={`/losses?placement=${it.stock_location_item_id}`} aria-label={`${name}のロスを登録`} className={link}>ロス</Link>
                  </div>
                </td>
              </tr>
            );
          })}
        </tbody>
      </table>
    </div>
  );
}

function Difference({ value }: { value: string }) {
  if (Number(value) < 0) return <Badge tone="warn">{minus(0, value)} 足りない</Badge>;
  return <>{Number(value) === 0 ? "ちょうど" : `${formatQuantity(value)} 多い`}</>;
}
