"use client";

import { ErrorNotice } from "@/components/error-notice";
import { Loading } from "@/components/loading";
import { PageTitle } from "@/components/page-title";
import { NightSteps } from "@/features/night/night-steps";
import { useLoad } from "@/features/session/use-load";
import { fetchOrderPage } from "./api";
import { OrderForm } from "./order-form";

// 発注の確認（S-15b）
export function OrderScreen() {
  const { data, error, reload } = useLoad("order", fetchOrderPage);
  if (!data) return <Loading error={error} />;

  const { locations, proposal } = data;
  const unchecked = locations.filter((it) => it.status !== "confirmed").map((it) => it.name);
  const noSupplier = proposal.items_without_supplier.map((it) => it.name);
  return (
    <>
      <PageTitle group="毎日の作業" note={`${proposal.delivery_date.replaceAll("-", "/")} に届く分`} title="発注の確認" />
      <NightSteps locations={locations} current="order" />
      <ErrorNotice error={error} />
      {unchecked.length > 0 && <p className="rounded-lg border border-warn px-4 py-3 text-warn">まだ確認していない場所（{unchecked.join("・")}）は、いつもの量（定数どおり）で発注と振り分けを作ります。</p>}
      {noSupplier.length > 0 && <p className="rounded-lg border border-warn px-4 py-3 text-warn">通常の仕入先が決まっていない商品は、ここに出ません: {noSupplier.join("・")}</p>}
      <OrderForm key={data.tonight.map((it) => it.id).join("-")} page={data} onReload={reload} />
    </>
  );
}
