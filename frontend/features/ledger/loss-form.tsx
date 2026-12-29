"use client";

import { type FormEvent, useState } from "react";
import { ErrorNotice } from "@/components/error-notice";
import { Button } from "@/components/ui/button";
import { SelectField } from "@/components/ui/field";
import { QuantityInput } from "@/components/ui/quantity-input";
import type { CodeValue } from "@/features/daily/code-values";
import { useAction } from "@/features/session/use-action";
import type { Stock } from "@/features/stocks/api";
import { ApiError } from "@/lib/api/client";
import { newId } from "@/lib/new-id";
import { formatQuantity, minus } from "@/lib/quantity";
import { recordLoss } from "./api";
import { ReasonSelect } from "./reason-select";

type Warning = { code: string; stock_quantity?: string };
type Props = { stocks: Stock[]; reasons: CodeValue[]; placementId?: number; onSaved: (message: string) => void };

export function LossForm({ stocks, reasons, placementId, onSaved }: Props) {
  const { run, error, setError, busy } = useAction();
  const opened = stocks.find((it) => it.stock_location_item_id === placementId);
  const [operationId] = useState(newId); // 登録できるまで同じ番号を使い、送り直しても1回分にする
  const [form, setForm] = useState({ place: String(opened?.stock_location.id ?? ""), placement: String(opened?.stock_location_item_id ?? ""), quantity: "", reason: "" });
  const places = new Map(stocks.map((it) => [it.stock_location.id, it.stock_location.name]));
  const chosen = stocks.find((it) => String(it.stock_location_item_id) === form.placement);
  const unit = chosen?.unit ?? "";
  const asked = error instanceof ApiError && error.code === "confirmation_required" ? (error.details as Warning[]) : [];
  // 直したら、前に確かめたことは使わない
  const change = (part: Partial<typeof form>) => { setForm((now) => ({ ...now, ...part })); setError(null); };

  async function submit(event: FormEvent) {
    event.preventDefault();
    await run(async () => {
      const entry = await recordLoss({
        stock_location_item_id: Number(form.placement), quantity: formatQuantity(form.quantity), reason_code_id: Number(form.reason), operation_id: operationId, acknowledged: asked.map((it) => it.code),
      });
      onSaved(`${entry.item.name} ${minus(0, entry.quantity)} ${unit}のロスを登録しました。`);
    });
  }

  return (
    <form onSubmit={submit} className="max-w-[640px]">
      <fieldset disabled={busy} className="flex flex-col gap-5">
        {asked.length === 0 && <ErrorNotice error={error} />}
        <SelectField id="place" label="場所" value={form.place} onChange={(event) => change({ place: event.target.value, placement: "" })}>
          <option value="" disabled>選んでください</option>
          {[...places].map(([id, name]) => <option key={id} value={id}>{name}</option>)}
        </SelectField>
        <SelectField id="placement" label="商品" value={form.placement} hint={chosen && `帳簿の在庫 ${formatQuantity(chosen.quantity)} ${unit}`} onChange={(event) => change({ placement: event.target.value })}>
          <option value="" disabled>{form.place ? "選んでください" : "先に場所を選んでください"}</option>
          {stocks.filter((it) => String(it.stock_location.id) === form.place).map((it) => <option key={it.stock_location_item_id} value={it.stock_location_item_id}>{it.item.name}</option>)}
        </SelectField>
        <div className="flex flex-col gap-1.5">
          <span className="font-bold">減った数 <span className="text-sm font-normal text-danger">※必須</span></span>
          <QuantityInput required label="減った数" unit={unit} value={form.quantity} onChange={(quantity) => change({ quantity })} />
        </div>
        <ReasonSelect reasons={reasons} typeName="ロス理由" value={form.reason} onChange={(reason) => change({ reason })} />
        {asked.length > 0 && (
          <div role="alert" className="flex flex-col gap-1 rounded-lg border-2 border-warn bg-white px-4 py-3">
            {asked.map((it) => <p key={it.code}>{it.code === "exceeds_stock" ? `帳簿の在庫（${formatQuantity(it.stock_quantity)} ${unit}）より多い数です。まちがいがないか確かめてください。` : "今日の在庫チェックで、もう数えています。数える前に捨てた物なら、残りの数に入っているので登録しないでください。"}</p>)}
          </div>
        )}
        <Button type="submit" className="self-start">{asked.length > 0 ? "確かめたので登録する" : "ロスを登録"}</Button>
      </fieldset>
    </form>
  );
}
