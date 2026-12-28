"use client";

import { useState } from "react";
import { Loading } from "@/components/loading";
import { PageTitle } from "@/components/page-title";
import { useLoad } from "@/features/session/use-load";
import { formatQuantity } from "@/lib/quantity";
import { fetchSorting } from "./api";

// 仕分け表（S-17）。チェックは画面の中だけの印で、記録には影響しない
export function SortingScreen() {
  const [date, setDate] = useState("");
  const { data, error } = useLoad(`sorting-${date}`, () => fetchSorting(date));

  return (
    <>
      <PageTitle group="毎日の作業" note="置いたらチェックを付けてください（記録には影響しません）" title="仕分け表" />
      <div className="flex flex-wrap items-center gap-4">
        <label className="flex items-center gap-2 font-bold">届く日
          <input type="date" value={date || data?.date || ""} onChange={(event) => setDate(event.target.value)} className="h-12 rounded-lg border border-muted bg-white px-3 font-normal" />
        </label>
        {data && <a href={`/api/v1/sorting_sheet.pdf?delivery_date=${data.date}`} target="_blank" rel="noreferrer" className="font-bold text-primary underline">印刷する（PDF）</a>}
      </div>
      {!data && <Loading error={error} />}
      {data?.places.length === 0 && <p>この日に届く予定の物はありません。</p>}
      <div className="grid gap-4 md:grid-cols-2">
        {data?.places.map((place) => (
          <section key={place.name} className="rounded-lg border border-line bg-white p-4">
            <h2 className="mb-1 font-bold">{place.name}（{place.lines.length}品）</h2>
            {place.lines.map((it, index) => (
              <label key={`${data.date}-${index}`} className="flex min-h-11 cursor-pointer items-center gap-3">
                <input type="checkbox" className="size-5" />
                <span>{it.item} <b>{formatQuantity(it.quantity)}</b> {it.unit} {it.from_unchecked && "（未確認）"}</span>
              </label>
            ))}
          </section>
        ))}
      </div>
    </>
  );
}
