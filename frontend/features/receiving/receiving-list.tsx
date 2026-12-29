"use client";

import { useRouter } from "next/navigation";
import { ErrorNotice } from "@/components/error-notice";
import { Loading } from "@/components/loading";
import { PageTitle } from "@/components/page-title";
import { Button } from "@/components/ui/button";
import { ButtonLink } from "@/components/ui/button-link";
import { useAction } from "@/features/session/use-action";
import { useLoad } from "@/features/session/use-load";
import { fetchDeliveries, openReceipt } from "./api";

const row = "flex flex-wrap items-center justify-between gap-3 rounded-lg border border-line bg-white p-4";

// 朝の検品の入口（S-16）。仕分けを待っている納品を仕入先ごとに並べる
export function ReceivingList() {
  const router = useRouter();
  const { data, error, reload } = useLoad("deliveries", fetchDeliveries);
  const { run, error: actionError, busy } = useAction();
  if (!data) return <Loading error={error} />;

  const { orders, receipts } = data;
  const count = orders.length + receipts.length;
  const open = (id: number) => run(async () => router.push(`/receiving/${(await openReceipt(id)).id}`));
  return (
    <>
      <PageTitle group="毎日の作業" note={`残り ${count} 件`} title="朝の検品">
        <div className="flex flex-wrap gap-3">
          <ButtonLink variant="outline" href="/receiving/off-order">発注にない納品を入れる</ButtonLink>
          <ButtonLink variant="outline" href="/sorting">仕分け表を見る</ButtonLink>
        </div>
      </PageTitle>
      <ErrorNotice error={actionError} onReload={reload} />
      {count === 0 ? <p className="text-success">仕分けを待っている納品はありません。夜の在庫チェックに進めます。</p> : (
        <p>予定どおりなら「届いた」を押すだけで終わります。違う物だけ数を直してください。</p>
      )}
      <ul className="flex flex-col gap-3">
        {receipts.map((it) => (
          <li key={`receipt-${it.id}`} className={row}>
            <b className="text-lg">{it.supplier_name}</b>
            <ButtonLink href={`/receiving/${it.id}`} aria-label={`${it.supplier_name}の仕分けを続ける`}>続ける</ButtonLink>
          </li>
        ))}
        {orders.map((it) => (
          <li key={it.id} className={row}>
            <b className="text-lg">{it.supplier_name}</b>
            <Button disabled={busy} aria-label={`${it.supplier_name}の納品を確かめる`} onClick={() => void open(it.id)}>届いた物を確かめる</Button>
          </li>
        ))}
      </ul>
    </>
  );
}
