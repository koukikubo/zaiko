"use client";

import { type FormEvent, useState } from "react";
import { Loading } from "@/components/loading";
import { PageTitle } from "@/components/page-title";
import { Button } from "@/components/ui/button";
import { fetchLocations } from "@/features/daily/api";
import { useLoad } from "@/features/session/use-load";
import { fetchStocks } from "./api";
import { StockTable } from "./stock-table";

const control = "h-12 rounded-lg border border-muted bg-white px-3 text-base font-normal";

// 在庫照会（S-11）。置き場所ごとの、今の数と定数との過不足
export function StockScreen() {
  const [place, setPlace] = useState("");
  const [word, setWord] = useState("");
  const [onlyShort, setOnlyShort] = useState(false);
  const { data: locations } = useLoad("locations", fetchLocations);
  const { data: stocks, error } = useLoad(`stocks-${place}-${word}`, () => fetchStocks({ q: word, stock_location_id: place }));
  const shown = stocks?.filter((it) => !onlyShort || Number(it.difference) < 0);

  function search(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setWord(String(new FormData(event.currentTarget).get("q")).trim());
  }

  return (
    <>
      <PageTitle group="見る" note="帳簿の数です。夜の在庫チェックで、実際の数に合わせます" title="在庫照会" />
      <form onSubmit={search} className="flex flex-wrap items-center gap-x-5 gap-y-3">
        <label className="flex items-center gap-2 font-bold">場所
          <select value={place} onChange={(event) => setPlace(event.target.value)} className={control}>
            <option value="">すべて</option>
            {locations?.map((it) => <option key={it.id} value={it.id}>{it.name}</option>)}
          </select>
        </label>
        <div className="flex items-center gap-2">
          <input type="search" name="q" aria-label="商品名・よみがな" placeholder="商品名・よみがな" className={`${control} w-44`} />
          <Button type="submit" variant="outline" className="px-4">探す</Button>
        </div>
        <label className="flex min-h-11 items-center gap-2"><input type="checkbox" checked={onlyShort} onChange={(event) => setOnlyShort(event.target.checked)} className="size-5" />足りない物だけ</label>
      </form>
      {!shown ? <Loading error={error} /> : shown.length === 0 ? <p>当てはまる商品はありません。</p> : <StockTable stocks={shown} />}
    </>
  );
}
