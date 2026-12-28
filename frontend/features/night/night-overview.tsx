"use client";

import { Loading } from "@/components/loading";
import { PageTitle } from "@/components/page-title";
import { ButtonLink } from "@/components/ui/button-link";
import { fetchDaily } from "@/features/daily/api";
import { useLoad } from "@/features/session/use-load";
import { NightSteps } from "./night-steps";
import { PendingNotice } from "./pending-notice";

// 夜の在庫チェック・発注の入口（S-15）
export function NightOverview() {
  const { data, error } = useLoad("night", fetchDaily);
  if (!data) return <Loading error={error} />;

  const { pending, locations } = data;
  const next = locations.find((it) => it.status !== "confirmed");
  return (
    <>
      <PageTitle group="毎日の作業" note={`${locations.length}か所のうち ${locations.filter((it) => it.status === "confirmed").length} か所が確認済み`} title="夜の在庫チェック・発注" />
      {pending.length > 0 ? <PendingNotice pending={pending} /> : (
        <>
          <p>場所ごとに残りを数えます。すべて終わったら、発注を確認します。</p>
          <NightSteps locations={locations} />
          <ButtonLink href={next ? `/night/${next.id}` : "/night/order"} className="self-start">{next ? "次の場所へ進む" : "発注へ進む"}</ButtonLink>
        </>
      )}
      {locations.length === 0 && <p>保管場所がまだありません。マスタで登録してください。</p>}
    </>
  );
}
