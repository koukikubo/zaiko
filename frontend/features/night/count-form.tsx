"use client";

import { type FormEvent, useState } from "react";
import { ErrorNotice } from "@/components/error-notice";
import { Button } from "@/components/ui/button";
import { QuantityInput } from "@/components/ui/quantity-input";
import { useAction } from "@/features/session/use-action";
import { formatQuantity, minus } from "@/lib/quantity";
import { confirmCount, type Count, saveCount } from "./api";

type Props = { count: Count; pars: Map<number, string>; nextLabel: string; onConfirmed: () => void; onReload: () => void };

// 残りの入力。空は「数えていない」なので、帳簿の数は最初から入れず、ボタンで入れる
export function CountForm({ count: opened, pars, nextLabel, onConfirmed, onReload }: Props) {
  const { run, error, busy } = useAction();
  const [count, setCount] = useState(opened);
  const [values, setValues] = useState(() => new Map(opened.lines.map((it) => [it.id, it.counted_quantity === null ? "" : formatQuantity(it.counted_quantity)])));
  const [asking, setAsking] = useState(false);
  const [saved, setSaved] = useState(false);
  const locked = count.status === "confirmed";
  const empty = opened.lines.filter((it) => !values.get(it.id)).length;

  function change(id: number, value: string) {
    setValues((now) => new Map(now).set(id, value));
    setSaved(false);
    setAsking(false);
  }
  const fillEmpty = () => opened.lines.forEach((it) => values.get(it.id) || change(it.id, formatQuantity(it.book_quantity)));

  async function save() {
    const next = await saveCount(count, opened.lines.map((it) => ({ id: it.id, counted_quantity: values.get(it.id) || null })));
    setCount(next);
    return next;
  }
  async function confirm(event: FormEvent) {
    event.preventDefault();
    if (empty > 0 && !asking) return setAsking(true);
    if (await run(async () => void (await confirmCount(await save())))) onConfirmed();
  }

  return (
    <form onSubmit={confirm} className="flex flex-col gap-4">
      <ErrorNotice error={error} onReload={onReload} />
      {!locked && (
        <div className="flex flex-wrap items-center gap-3">
          <Button variant="outline" onClick={fillEmpty} disabled={empty === 0 || busy}>空の所に帳簿の数を入れる</Button>
          <span className="text-sm text-sub">違う物だけ「残り」を直してください。</span>
        </div>
      )}
      <ul className="flex flex-col gap-2 lg:gap-0 lg:rounded-lg lg:border lg:border-line lg:bg-white">
        {opened.lines.map((it) => {
          const par = pars.get(it.stock_location_item_id);
          const value = values.get(it.id)!;
          const short = par && value !== "" ? Math.max(0, Number(minus(par, value))) : null;
          return (
            <li key={it.id} className="flex flex-wrap items-center gap-x-6 gap-y-2 rounded-lg border border-line bg-white p-3.5 lg:rounded-none lg:border-0 lg:border-b lg:px-4 lg:py-2.5 lg:last:border-b-0">
              <span className="w-full font-bold lg:w-56">{it.item.name}</span>
              <span className="text-sm text-sub lg:w-28">帳簿 {formatQuantity(it.book_quantity)} {it.unit}</span>
              <span className="text-sm text-sub lg:w-28">定数 {formatQuantity(par)} {it.unit}</span>
              <QuantityInput label={`${it.item.name}の残り`} unit={it.unit} decimals={it.decimal_places} base={it.book_quantity} value={value} disabled={locked || busy} onChange={(next) => change(it.id, next)} />
              {short !== null && <span className={`text-sm ${short > 0 ? "font-bold text-warn" : "text-success"}`}>{short > 0 ? `足りない数 ${formatQuantity(short)} ${it.unit}` : "足りています"}</span>}
            </li>
          );
        })}
      </ul>
      {opened.lines.length === 0 && <p>この場所に置く商品がまだありません。マスタの「置き場所と定数」で登録してください。</p>}
      {asking && <p role="alert" className="rounded-lg border border-warn px-4 py-3 text-warn">{empty}品が空です。空の商品は「数えていない」として、いつもの量（定数どおり）で発注します。</p>}
      {locked ? <p className="font-bold text-success">この場所は確認済みです。</p> : (
        <div className="sticky bottom-0 flex items-center gap-2 border-t border-line bg-paper py-3">
          <Button type="submit" disabled={busy} className="flex-1 px-3 sm:flex-none sm:px-6">{asking ? "空のまま確認済みにする" : `確認済みにして ${nextLabel}へ`}</Button>
          <Button variant="outline" aria-label="途中まで保存" className="px-4 sm:px-6" disabled={busy} onClick={() => void run(save).then(setSaved)}><span className="sm:hidden">保存</span><span className="hidden sm:inline">途中まで保存</span></Button>
          {saved && <span role="status" className="text-success">保存しました。</span>}
        </div>
      )}
    </form>
  );
}
