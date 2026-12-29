"use client";

import { type FormEvent, useState } from "react";
import { ErrorNotice } from "@/components/error-notice";
import { Button } from "@/components/ui/button";
import { QuantityInput } from "@/components/ui/quantity-input";
import { fetchCodeValues } from "@/features/daily/code-values";
import { useAction } from "@/features/session/use-action";
import { useLoad } from "@/features/session/use-load";
import { formatQuantity } from "@/lib/quantity";
import { correctEntry, ENTRY_TYPES, type Entry } from "./api";
import { ReasonSelect } from "./reason-select";

type Props = { entry: Entry; onSaved: () => void; onClose: () => void; onReload: () => void };
const DIRECTIONS = [["-", "減った"], ["", "増えた"]] as const;

// 在庫メンテナンス（S-09）。元の記録は残り、打ち消す行と正しい行が足される
export function CorrectForm({ entry, onSaved, onClose, onReload }: Props) {
  const { run, error, busy } = useAction();
  const { data: reasons, error: loadError } = useLoad("correction-reasons", () => fetchCodeValues("CORRECTION_REASON"));
  const [sign, setSign] = useState(Number(entry.quantity) < 0 ? "-" : "");
  const [quantity, setQuantity] = useState(formatQuantity(Math.abs(Number(entry.quantity))));
  const [reason, setReason] = useState("");
  const bothWays = ["nightly_count", "adjust"].includes(entry.entry_type); // 仕入が減る・ロスが増えることはない
  const word = DIRECTIONS.find(([it]) => it === sign)![1];

  async function submit(event: FormEvent) {
    event.preventDefault();
    const correct = Number(quantity) === 0 ? "0" : `${sign}${formatQuantity(quantity)}`;
    if (await run(() => correctEntry(entry.id, { correct_quantity: correct, reason_code_id: Number(reason) }))) onSaved();
  }

  return (
    <form onSubmit={submit} aria-label="訂正" className="max-w-[640px] rounded-lg border-2 border-primary bg-white p-4">
      <fieldset disabled={busy} className="flex flex-col gap-4">
        <h2 className="text-lg font-bold">{entry.item.name}（{entry.stock_location.name}）の{ENTRY_TYPES[entry.entry_type]}を訂正する</h2>
        <ErrorNotice error={error ?? loadError} onReload={onReload} />
        <p className="text-sm text-sub">元の記録は消えずに残ります。なかったことにするときは、0 にしてください。</p>
        {bothWays && (
          <div role="radiogroup" aria-label="増減" className="flex gap-5">
            {DIRECTIONS.map(([value, label]) => <label key={label} className="flex min-h-11 items-center gap-2"><input type="radio" name="sign" checked={sign === value} onChange={() => setSign(value)} className="size-5" />{label}</label>)}
          </div>
        )}
        <div className="flex flex-wrap items-center gap-3"><b>正しい数（{word}数）</b><QuantityInput required label="正しい数" unit="" value={quantity} onChange={setQuantity} /></div>
        {reasons && <ReasonSelect reasons={reasons} typeName="訂正理由" value={reason} onChange={setReason} />}
        <div className="flex flex-wrap gap-3"><Button type="submit" disabled={!reasons}>この内容で訂正する</Button><Button variant="outline" onClick={onClose}>やめる</Button></div>
      </fieldset>
    </form>
  );
}
