"use client";

import { type FormEvent, useState } from "react";
import { ErrorNotice } from "@/components/error-notice";
import { Button } from "@/components/ui/button";
import type { CodeValue } from "@/features/daily/code-values";
import { useAction } from "@/features/session/use-action";
import { formatQuantity, minus, sum } from "@/lib/quantity";
import { completeReceipt, type Receipt, type ReceiptLine, saveReceipt, type SentLine } from "./api";
import { ReceiptItem } from "./receipt-item";

type Props = { receipt: Receipt; reasons: CodeValue[]; onReload: () => void; onCompleted: () => void };

const totalOf = (lines: ReceiptLine[]) => sum(lines.map((it) => it.received_quantity));
const toSent = (it: ReceiptLine): SentLine => ({ id: it.id, received_quantity: formatQuantity(it.received_quantity), diff_code_id: it.diff_code_id, unit_price: it.unit_price });

export function ReceiptForm({ receipt: opened, reasons, onReload, onCompleted }: Props) {
  const { run, error, busy } = useAction();
  const [totals, setTotals] = useState(new Map<number, string>()); // 直したが、まだ場所ごとに振り分けていない合計
  const [receipt, setReceipt] = useState(opened);
  const [lines, setLines] = useState(() => opened.lines.map((it) => ({ ...it, received_quantity: formatQuantity(it.received_quantity) })));
  const [dirty, setDirty] = useState(false);
  const locked = receipt.status === "completed";
  const items = [...new Set(lines.map((it) => it.supplier_item_id))].map((id) => lines.filter((it) => it.supplier_item_id === id));
  const unsettled = items.find((own) => minus(totals.get(own[0]!.supplier_item_id) ?? totalOf(own), totalOf(own)) !== "0");
  const asPlanned = !dirty && !unsettled && lines.every((it) => Number(it.received_quantity) === Number(it.planned_quantity));

  function change(changed: ReceiptLine[]) {
    setLines((now) => now.map((it) => changed.find((found) => found.id === it.id) ?? it));
    // 単価や理由だけの変更では、まだ振り分けていない合計を残す
    if (changed.some((it) => lines.some((now) => now.id === it.id && now.received_quantity !== it.received_quantity)))
      setTotals((now) => new Map([...now].filter(([id]) => id !== changed[0]!.supplier_item_id)));
    setDirty(true);
  }
  // 直していなければ送らない
  async function save() {
    if (unsettled) throw new Error(`${unsettled[0]!.item.name}の合計が、場所ごとの数と合いません。「この合計で振り分ける」を押してください。`);
    if (!dirty) return receipt;
    const next = await saveReceipt(receipt, lines.map(toSent));
    setReceipt(next);
    setDirty(false);
    return next;
  }
  async function complete(event: FormEvent) {
    event.preventDefault();
    if (await run(async () => void (await completeReceipt(await save())))) onCompleted();
  }

  return (
    <form onSubmit={complete} className="flex flex-col gap-4">
      <ErrorNotice error={error} onReload={onReload} />
      <fieldset disabled={busy} className="contents">
        <ul className="flex flex-col gap-2">
          {items.map((own) => {
            const id = own[0]!.supplier_item_id;
            return <ReceiptItem key={id} receipt={receipt} lines={own} total={totals.get(id) ?? totalOf(own)} reasons={reasons} locked={locked} onChange={change} onTotal={(it) => setTotals((now) => new Map(now).set(id, it))} />;
          })}
        </ul>
      </fieldset>
      {locked ? <p className="font-bold text-success">仕分完了しています。</p> : (
        <div className="sticky bottom-0 flex items-center gap-2 border-t border-line bg-paper py-3">
          <Button type="submit" disabled={busy} className="flex-1 px-3 sm:flex-none sm:px-6">{asPlanned ? "予定どおり届いた（仕分完了）" : "この内容で仕分完了"}</Button>
          <Button variant="outline" aria-label="途中まで保存" className="px-4 sm:px-6" disabled={busy || !dirty} onClick={() => void run(save)}><span className="sm:hidden">保存</span><span className="hidden sm:inline">途中まで保存</span></Button>
        </div>
      )}
    </form>
  );
}
