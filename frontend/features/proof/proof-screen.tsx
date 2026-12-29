"use client";

import { useState } from "react";
import { Loading } from "@/components/loading";
import { PageTitle } from "@/components/page-title";
import { useSession } from "@/features/session/session-provider";
import { useLoad } from "@/features/session/use-load";
import { api } from "@/lib/api/client";
import { addDays, daysBetween, todayText } from "@/lib/date";
import { type ProofRow, ProofTable } from "./proof-table";

const MAX_DAYS = 31;
const control = "h-12 rounded-lg border border-muted bg-white px-3 font-normal";
const link = "inline-flex min-h-12 items-center font-bold text-primary underline";

function problemOf(from: string, to: string) {
  if (!from || !to) return "日付を入れてください。";
  if (daysBetween(from, to) < 0) return "「から」を「まで」より前の日にしてください。";
  return daysBetween(from, to) >= MAX_DAYS ? `期間は${MAX_DAYS}日分までです。` : null;
}

// 伝票プルーフリスト（FR-24）。だれが・いつ・何を・どう変えたかの一覧
export function ProofScreen({ today = todayText() }: { today?: string }) {
  const { session } = useSession();
  const [from, setFrom] = useState(addDays(today, -6));
  const [to, setTo] = useState(today);
  const [basis, setBasis] = useState("business_date");
  const [history, setHistory] = useState(false);
  const problem = problemOf(from, to);

  return (
    <>
      <PageTitle group="見る" note="発注・仕分け・在庫チェック・ロス・訂正の記録です" title="伝票プルーフリスト" />
      {session.operator?.role !== "manager" ? <p role="alert">この画面を使えるのは管理者だけです。管理者を入力担当にしてください。</p> : (
        <>
          <div className="flex flex-wrap items-center gap-x-5 gap-y-3">
            <label className="flex items-center gap-2 font-bold">見方
              <select value={basis} onChange={(event) => setBasis(event.target.value)} className={control}><option value="business_date">伝票日付</option><option value="entered_on">入力日付</option></select>
            </label>
            <label className="flex items-center gap-2 font-bold">から<input type="date" value={from} onChange={(event) => setFrom(event.target.value)} className={control} /></label>
            <label className="flex items-center gap-2 font-bold">まで<input type="date" value={to} onChange={(event) => setTo(event.target.value)} className={control} /></label>
            <label className="flex min-h-11 items-center gap-2"><input type="checkbox" checked={history} onChange={(event) => setHistory(event.target.checked)} className="size-5" />修正履歴を含める</label>
          </div>
          {problem ? <p role="alert" className="font-bold text-danger">{problem}</p> : <ProofRows params={new URLSearchParams({ from, to, basis, ...(history && { history: "true" }) }).toString()} />}
        </>
      )}
    </>
  );
}

function ProofRows({ params }: { params: string }) {
  const { data, error } = useLoad(params, () => api<{ rows: ProofRow[] }>(`/proof_list?${params}`));
  if (!data) return <Loading error={error} />;
  if (data.rows.length === 0) return <p>この条件に当てはまる記録はありません。</p>;
  return (
    <>
      <p className="flex flex-wrap items-center gap-x-5">{data.rows.length} 行
        <a href={`/api/v1/proof_list.pdf?${params}`} target="_blank" rel="noreferrer" className={link}>PDF で出す</a>
        <a href={`/api/v1/proof_list.csv?${params}`} className={link}>CSV で出す</a>
      </p>
      <ProofTable rows={data.rows} />
    </>
  );
}
