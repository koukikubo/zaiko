"use client";

import { useState } from "react";
import { Loading } from "@/components/loading";
import { PageTitle } from "@/components/page-title";
import { Button } from "@/components/ui/button";
import { fetchLocations } from "@/features/daily/api";
import { useSession } from "@/features/session/session-provider";
import { useLoad } from "@/features/session/use-load";
import { ENTRY_TYPES, type Entry, fetchEntries, type Filter } from "./api";
import { CorrectForm } from "./correct-form";
import { LedgerTable } from "./ledger-table";

const control = "h-12 rounded-lg border border-muted bg-white px-3 text-base font-normal";
const EMPTY: Filter = { item_id: "", stock_location_id: "", entry_type: "", business_date: "" };

// 在庫の出入り（受払台帳）。管理者は、ここからまちがいを訂正する
export function LedgerScreen({ initial = {} }: { initial?: Partial<Filter> }) {
  const { session } = useSession();
  const [filter, setFilter] = useState({ ...EMPTY, ...initial });
  const [page, setPage] = useState(1);
  const [correcting, setCorrecting] = useState<Entry | null>(null);
  const [saved, setSaved] = useState(false);
  const { data: locations } = useLoad("locations", fetchLocations);
  const { data, error, reload } = useLoad(`ledger-${JSON.stringify(filter)}-${page}`, () => fetchEntries(filter, page));
  const canCorrect = session.operator?.role === "manager";
  const close = () => setCorrecting(null);
  const turn = (next: number) => { setPage(next); setSaved(false); close(); };
  const narrow = (part: Partial<Filter>) => { setFilter((now) => ({ ...now, ...part })); turn(1); };

  return (
    <>
      <PageTitle group="見る" note="在庫が増えた・減った記録です。新しい順に出します" title="在庫の出入り" />
      <div className="flex flex-wrap items-center gap-x-5 gap-y-3">
        <label className="flex items-center gap-2 font-bold">場所
          <select value={filter.stock_location_id} onChange={(event) => narrow({ stock_location_id: event.target.value })} className={control}>
            <option value="">すべて</option>{locations?.map((it) => <option key={it.id} value={it.id}>{it.name}</option>)}
          </select>
        </label>
        <label className="flex items-center gap-2 font-bold">種類
          <select value={filter.entry_type} onChange={(event) => narrow({ entry_type: event.target.value })} className={control}>
            <option value="">すべて</option>{Object.entries(ENTRY_TYPES).map(([value, label]) => <option key={value} value={value}>{label}</option>)}
          </select>
        </label>
        <label className="flex items-center gap-2 font-bold">営業日<input type="date" value={filter.business_date} onChange={(event) => narrow({ business_date: event.target.value })} className={control} /></label>
        {filter.item_id && <Button variant="outline" onClick={() => narrow({ item_id: "" })}>すべての商品を見る</Button>}
      </div>
      {saved && <p role="status" className="font-bold text-success">訂正しました。</p>}
      {correcting && canCorrect && <CorrectForm key={correcting.id} entry={correcting} onClose={close} onReload={() => { close(); reload(); }} onSaved={() => { close(); setSaved(true); reload(); }} />}
      {!data ? <Loading error={error} /> : data.inventory_ledger_entries.length === 0 ? <p>当てはまる記録はありません。</p> : (
        <LedgerTable entries={data.inventory_ledger_entries} canCorrect={canCorrect} onCorrect={(it) => { setCorrecting(it); setSaved(false); window.scrollTo?.({ top: 0 }); }} />
      )}
      <div className="flex gap-3">
        {page > 1 && <Button variant="outline" onClick={() => turn(page - 1)}>前の100件</Button>}
        {data?.next_page && <Button variant="outline" onClick={() => turn(page + 1)}>次の100件</Button>}
      </div>
    </>
  );
}
