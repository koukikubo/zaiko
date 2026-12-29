"use client";

import { useState } from "react";
import { Loading } from "@/components/loading";
import { PageTitle } from "@/components/page-title";
import { ButtonLink } from "@/components/ui/button-link";
import { fetchCodeValues } from "@/features/daily/code-values";
import { useLoad } from "@/features/session/use-load";
import { fetchStocks } from "@/features/stocks/api";
import { LossForm } from "./loss-form";

const load = async () => {
  const [stocks, reasons] = await Promise.all([fetchStocks(), fetchCodeValues("LOSS_REASON")]);
  return { stocks, reasons };
};

// ロス登録（S-07）
export function LossScreen({ placementId }: { placementId?: number }) {
  const { data, error, reload } = useLoad("losses", load);
  const [saved, setSaved] = useState<string[]>([]);
  if (!data) return <Loading error={error} />;

  return (
    <>
      <PageTitle group="毎日の作業" note="捨てた物・だめになった物を、在庫から減らします" title="ロス登録">
        <ButtonLink variant="outline" href="/ledger?type=loss">登録したロスを見る</ButtonLink>
      </PageTitle>
      {saved.length > 0 && <p role="status" className="font-bold text-success">{saved.at(-1)}</p>}
      <LossForm key={saved.length} {...data} placementId={saved.length === 0 ? placementId : undefined} onSaved={(message) => { setSaved((now) => [...now, message]); reload(); }} />
    </>
  );
}
