"use client";

import { useRouter } from "next/navigation";
import { ErrorNotice } from "@/components/error-notice";
import { Loading } from "@/components/loading";
import { PageTitle } from "@/components/page-title";
import { Button } from "@/components/ui/button";
import { useAction } from "@/features/session/use-action";
import { useLoad } from "@/features/session/use-load";
import { fetchCountPage, startCount } from "./api";
import { CountForm } from "./count-form";
import { NightSteps } from "./night-steps";
import { PendingNotice } from "./pending-notice";

// 夜の在庫チェック（S-15）。1か所ずつ順に進む
export function CountScreen({ locationId }: { locationId: number }) {
  const router = useRouter();
  const { data, error, reload } = useLoad(`count-${locationId}`, () => fetchCountPage(locationId));
  const action = useAction();
  if (!data) return <Loading error={error} />;

  const { pending, locations, count, pars } = data;
  const index = locations.findIndex((it) => it.id === locationId);
  const location = locations[index];
  if (!location) return <p role="alert">この保管場所は見つかりません。</p>;
  // 後ろの場所から探し、なければ前に残した場所へ戻る
  const next = [...locations.slice(index + 1), ...locations.slice(0, index)].find((it) => it.status !== "confirmed");

  return (
    <>
      <PageTitle group="毎日の作業" note={`夜の在庫チェック ・ ${index + 1} / ${locations.length} か所`} title={location.name} />
      <NightSteps locations={locations} current={locationId} />
      <ErrorNotice error={error ?? action.error} onReload={reload} />
      {pending.length > 0 && count?.status !== "confirmed" ? <PendingNotice pending={pending} /> : count ? (
        <CountForm key={`${count.id}-${count.lock_version}`} count={count} pars={pars} nextLabel={next?.name ?? "発注の確認"} onReload={reload}
          onConfirmed={() => router.push(next ? `/night/${next.id}` : "/night/order")} />
      ) : (
        <Button className="self-start" disabled={action.busy} onClick={() => void action.run(() => startCount(locationId)).then((done) => done && reload())}>
          {location.name}を数え始める
        </Button>
      )}
    </>
  );
}
