"use client";

import { type FormEvent, useState } from "react";
import { ErrorNotice } from "@/components/error-notice";
import { Button } from "@/components/ui/button";
import { useAction } from "@/features/session/use-action";
import { AddItem } from "./add-item";
import { cancelOrder, type fetchOrderPage, issueOrders, type OrderLine } from "./api";
import { IssuedOrders } from "./issued-orders";
import { addLine, OrderLines } from "./order-lines";

export function OrderForm({ page, onReload }: { page: Awaited<ReturnType<typeof fetchOrderPage>>; onReload: () => void }) {
  const { run, error, busy } = useAction();
  const [lines, setLines] = useState(page.lines);
  const candidates = page.candidates.filter((it) => !lines.some((line) => line.supplierItemId === it.supplierItemId));
  const change = (line: OrderLine) => setLines((now) => now.map((it) => (it.supplierItemId === line.supplierItemId ? line : it)));
  const isEmpty = !lines.some((it) => Number(it.quantity) > 0);

  // 知っている発注書の番号も送る。知らない発注書があれば、二重の注文を防ぐためサーバーが断る
  async function submit(event: FormEvent) {
    event.preventDefault();
    if (await run(() => issueOrders(lines, page.tonight.map((it) => it.id)))) onReload();
  }

  return (
    <form onSubmit={submit} className="flex flex-col gap-5">
      <ErrorNotice error={error} onReload={onReload} />
      <IssuedOrders orders={page.tonight} busy={busy} onCancel={(id) => void run(() => cancelOrder(id)).then((done) => done && onReload())} />
      {lines.length === 0 && <p>発注する物はありません。必要な物があれば、下から追加してください。</p>}
      <fieldset disabled={busy} className="contents">
        <OrderLines lines={lines} onChange={change} />
        <AddItem candidates={candidates} onAdd={(it) => setLines((now) => [...now, addLine(it)])} />
      </fieldset>
      <div className="flex flex-col items-start gap-1.5">
        <Button type="submit" disabled={busy || isEmpty}>発注書と仕分け表をつくる</Button>
        <p className="text-sm text-sub">仕入先ごとの発注書（PDF）と、届く日の仕分け表ができます。仕入先へは自動で送りません。</p>
      </div>
    </form>
  );
}
