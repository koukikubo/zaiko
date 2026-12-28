import { QuantityInput } from "@/components/ui/quantity-input";
import { formatQuantity, formatYen, multiply } from "@/lib/quantity";
import { allocate } from "./allocate";
import type { Candidate, OrderLine } from "./api";

type Props = { lines: OrderLine[]; onChange: (line: OrderLine) => void };

const withQuantity = (line: OrderLine, quantity: string): OrderLine => {
  const planned = new Map(allocate(line.proposed, multiply(line.unitsPerPurchase, quantity || 0)).map((it) => [it.id, it.planned]));
  return { ...line, quantity, slots: line.slots.map((it) => ({ ...it, planned: planned.get(it.id)! })) };
};

// 仕入先ごとの発注の明細（カンプ OrderConfirm）
export function OrderLines({ lines, onChange }: Props) {
  const suppliers = new Map(lines.map((it) => [it.supplier.id, it.supplier.name]));

  return [...suppliers].map(([id, name]) => {
    const own = lines.filter((it) => it.supplier.id === id);
    return (
      <section key={id} aria-label={name} className="rounded-lg border border-line bg-white">
        <h2 className="border-b border-line bg-side px-4 py-2 font-bold">{name}（{own.filter((it) => Number(it.quantity) > 0).length}品）</h2>
        <ul>
          {own.map((line) => (
            <li key={line.supplierItemId} className="flex flex-wrap items-center gap-x-6 gap-y-2 border-b border-line px-4 py-3 last:border-b-0">
              <span className="w-full font-bold lg:w-52">{line.item.name}<span className="ml-2 text-sm font-normal text-sub">{line.added ? "追加" : "夜のチェック"}</span></span>
              <QuantityInput label={`${line.item.name}の発注数`} unit={line.unit} value={line.quantity} onChange={(it) => onChange(withQuantity(line, it))} />
              <span className="text-sm text-sub">
                {Number(line.masterPrice) > 0 ? formatYen(line.masterPrice) : (
                  <label className="flex items-center gap-1.5">単価
                    <input aria-label={`${line.item.name}の単価`} inputMode="decimal" pattern="[0-9]+([.][0-9]{1,2})?" placeholder="未設定" value={line.price}
                      onChange={(event) => onChange({ ...line, price: event.target.value })} className="h-12 w-24 rounded-lg border border-muted px-2 text-right text-base" />円
                  </label>
                )}
              </span>
              <span className="text-sm text-sub">
                {line.slots.filter((it) => Number(it.planned) > 0).map((it) => `${it.place} ${formatQuantity(it.planned)}`).join("・") || (line.slots.length === 0 ? "置き場所がないため発注できません" : "発注しません")}
              </span>
            </li>
          ))}
        </ul>
      </section>
    );
  });
}

export const addLine = (candidate: Candidate): OrderLine => withQuantity({ ...candidate, proposed: candidate.slots, price: "", quantity: "1", added: true }, "1");
