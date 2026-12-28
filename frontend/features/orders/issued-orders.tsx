"use client";

import { useState } from "react";
import { Button } from "@/components/ui/button";
import type { Order } from "./api";

const link = "inline-flex min-h-12 items-center font-bold underline";

// 今夜すでに出した発注書。印刷と取り消し
export function IssuedOrders({ orders, busy, onCancel }: { orders: Order[]; busy: boolean; onCancel: (id: number) => void }) {
  const [asking, setAsking] = useState<number | null>(null);
  if (orders.length === 0) return null;

  return (
    <section aria-label="今夜の発注書" className="rounded-lg border border-success bg-success-bg p-4">
      <h2 className="font-bold text-success">今夜の発注書</h2>
      <ul>
        {orders.map(({ id, supplier, sequence }) => (
          <li key={id} className="flex flex-wrap items-center gap-x-5">
            <span>{supplier.name}{sequence > 1 && `（${sequence}枚目）`}</span>
            <a href={`/api/v1/purchase_orders/${id}/sheet`} target="_blank" rel="noreferrer" aria-label={`${supplier.name}の発注書を開く`} className={`${link} text-primary`}>発注書（PDF）</a>
            {asking === id ? (
              <><Button variant="outline" disabled={busy} onClick={() => { setAsking(null); onCancel(id); }}>本当に取り消す</Button><Button variant="outline" onClick={() => setAsking(null)}>やめる</Button></>
            ) : (
              <button type="button" aria-label={`${supplier.name}の発注を取り消す`} className={`${link} cursor-pointer text-danger`} onClick={() => setAsking(id)}>取り消す</button>
            )}
          </li>
        ))}
      </ul>
      <p className="text-sm text-sub">取り消しても、すでに仕入先へ送った注文は止まりません。電話などで伝えてください。</p>
      <a href={`/api/v1/sorting_sheet.pdf?delivery_date=${orders[0]!.delivery_date}`} target="_blank" rel="noreferrer" className={`${link} text-primary`}>届く日の仕分け表（PDF）</a>
    </section>
  );
}
