"use client";

import { useState } from "react";
import { ErrorNotice } from "@/components/error-notice";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { QuantityInput } from "@/components/ui/quantity-input";
import type { CodeValue } from "@/features/daily/code-values";
import { useAction } from "@/features/session/use-action";
import { formatQuantity, sum } from "@/lib/quantity";
import { fetchShortage, type Receipt, type ReceiptLine } from "./api";

type Props = { receipt: Receipt; lines: ReceiptLine[]; total: string; reasons: CodeValue[]; locked: boolean; onChange: (lines: ReceiptLine[]) => void; onTotal: (total: string) => void };
const isDifferent = (it: ReceiptLine) => Number(it.received_quantity) !== Number(it.planned_quantity);

// 1つの商品。ふだんは予定だけを出し、違うときに開いて直す
export function ReceiptItem({ receipt, lines, total, reasons, locked, onChange, onTotal }: Props) {
  const { run, error, busy } = useAction();
  const { item, unit, supplier_item_id: supplierItemId } = lines[0]!;
  const planned = sum(lines.map((it) => it.planned_quantity));
  const [editing, setEditing] = useState(lines.some(isDifferent));
  const [needsPrice] = useState(Number(lines[0]!.unit_price) === 0);
  const ordered = receipt.purchase_order_id !== null;
  const different = lines.some(isDifferent);
  const reason = lines.find((it) => it.diff_code_id)?.diff_code_id ?? null;

  // 理由は、予定と違う行にだけ付ける
  const update = (next: ReceiptLine[], diff = reason) => onChange(next.map((it) => ({ ...it, diff_code_id: ordered && isDifferent(it) ? diff : null })));
  const distribute = () => run(async () => {
    const plan = await fetchShortage(receipt.id, supplierItemId, total);
    update(lines.map((it) => ({ ...it, received_quantity: formatQuantity(plan.find((found) => found.id === it.id)?.received_quantity ?? it.received_quantity) })));
  });

  return (
    <li><fieldset disabled={busy} className="flex flex-col gap-3 rounded-lg border border-line bg-white p-4">
      <div className="flex flex-wrap items-center gap-x-5 gap-y-2">
        <b className="lg:w-52">{item.name}</b>
        {ordered && <span>発注 {formatQuantity(planned)} {unit}</span>}
        <span className="text-sm text-sub">{lines.map((it) => `${it.stock_location.name} ${formatQuantity(it.received_quantity || "0")}`).join("・")}</span>
        {ordered && different && <Badge tone="warn">予定と違う</Badge>}
        {!locked && !editing && <Button variant="outline" className="ml-auto" aria-label={`${item.name}の数を直す`} onClick={() => setEditing(true)}>数を直す</Button>}
      </div>
      {needsPrice && !locked && (
        <label className="flex items-center gap-2 text-sm">単価（未設定）
          <input aria-label={`${item.name}の単価`} inputMode="decimal" pattern="[0-9]+([.][0-9]{1,2})?" className="h-12 w-28 rounded-lg border border-muted px-2 text-right text-base"
            value={Number(lines[0]!.unit_price) === 0 ? "" : lines[0]!.unit_price} onChange={(event) => update(lines.map((it) => ({ ...it, unit_price: event.target.value || "0" })))} />円
        </label>
      )}
      {editing && !locked && (
        <div className="flex flex-col gap-3 border-t border-line pt-3">
          <ErrorNotice error={error} />
          {ordered && lines.length > 1 && (
            <div className="flex flex-wrap items-center gap-3">
              <span className="w-32 text-sm">届いた合計</span>
              <QuantityInput label={`${item.name}の届いた合計`} unit={unit} value={total} onChange={onTotal} />
              <Button variant="outline" disabled={total === ""} onClick={() => void distribute()}>この合計で振り分ける</Button>
            </div>
          )}
          {lines.map((line) => (
            <div key={line.id} className="flex flex-wrap items-center gap-3">
              <span className="w-32 text-sm">{line.stock_location.name}</span>
              <QuantityInput required label={`${item.name}・${line.stock_location.name}に入れた数`} unit={unit} value={line.received_quantity}
                onChange={(value) => update(lines.map((it) => (it.id === line.id ? { ...it, received_quantity: value } : it)))} />
            </div>
          ))}
          {ordered && different && (
            <label className="flex flex-wrap items-center gap-3 text-sm"><span className="w-32">違った理由</span>
              <select required aria-label={`${item.name}が違った理由`} value={reason ?? ""} onChange={(event) => update(lines, Number(event.target.value))} className="h-12 rounded-lg border border-muted bg-white px-3 text-base">
                <option value="" disabled>選んでください</option>
                {reasons.map((it) => <option key={it.id} value={it.id}>{it.name}</option>)}
              </select>
            </label>
          )}
          {ordered && different && reasons.length === 0 && <p className="text-sm text-danger">理由の選択肢がありません。基本コードマスタの「検品の差異区分」に登録してください。</p>}
        </div>
      )}
    </fieldset></li>
  );
}
