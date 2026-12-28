"use client";

import type { ReactNode } from "react";
import { Loading } from "@/components/loading";
import { PageTitle } from "@/components/page-title";
import { Badge } from "@/components/ui/badge";
import { ButtonLink } from "@/components/ui/button-link";
import { fetchDaily, supplierNames } from "@/features/daily/api";
import { useLoad } from "@/features/session/use-load";

// ホーム（S-02）。今日やることを出す。店舗マップと補充の記録は API がないので、まだ出さない
export function HomeScreen() {
  const { data, error } = useLoad("home", fetchDaily);
  if (!data) return <Loading error={error} />;

  const { pending, locations } = data;
  const confirmed = locations.filter((it) => it.status === "confirmed").length;
  const finished = locations.length > 0 && confirmed === locations.length;

  return (
    <>
      <PageTitle group="見る" note="今日やること" title="ホーム" />
      {pending.length > 0 && (
        <section role="alert" className="flex flex-col items-start gap-3 rounded-lg border-2 border-danger bg-white p-5">
          <h2 className="text-xl font-bold text-danger">朝の仕分けが終わっていません</h2>
          <p>{supplierNames(pending)}の納品が残っています。仕分完了を押すまで、夜の在庫チェックは始められません。</p>
          <ButtonLink href="/receiving">仕分けをする</ButtonLink>
        </section>
      )}
      <section aria-label="今日やること" className="grid gap-3 md:grid-cols-2">
        <Card title="朝の検品" badge={pending.length > 0 ? <Badge tone="danger">残り {pending.length} 件</Badge> : <Badge tone="success">残りなし</Badge>}>
          <p>{pending.length > 0 ? "届いた物を確かめて、仕分完了を押してください。" : "仕分けを待っている納品はありません。"}</p>
        </Card>
        <Card title="夜の在庫チェック・発注" badge={finished ? <Badge tone="success">完了</Badge> : <Badge tone="warn">これから</Badge>}>
          <p>{locations.length}か所のうち {confirmed} か所が確認済み</p>
          {pending.length === 0 && (
            <ButtonLink href={finished ? "/night/order" : "/night"} className="min-h-10 px-4 text-[15px]">
              {finished ? "発注を見る" : confirmed > 0 ? "チェックを続ける" : "チェックを始める"}
            </ButtonLink>
          )}
        </Card>
      </section>
    </>
  );
}

function Card({ title, badge, children }: { title: string; badge: ReactNode; children: ReactNode }) {
  return (
    <div className="flex flex-col items-start gap-2 rounded-lg border border-line bg-white px-4.5 py-4 text-sm text-sub">
      <div className="flex w-full items-center justify-between gap-2"><h2 className="text-[17px] font-bold text-ink">{title}</h2>{badge}</div>
      {children}
    </div>
  );
}
