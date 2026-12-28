"use client";

import { Loading } from "@/components/loading";
import { PageTitle } from "@/components/page-title";
import { useLoad } from "@/features/session/use-load";
import { api } from "@/lib/api/client";
import { masters } from "./definitions";
import { MasterScreen } from "./master-screen";

// 1つの商品の、置き場所と定数・仕入先（S-13a の続き）
export function ItemDetailScreen({ itemId }: { itemId: number }) {
  const { data, error } = useLoad(`item-${itemId}`, async () => (await api<{ item: { name: string } }>(`/items/${itemId}`)).item);
  if (!data) return <Loading error={error} />;
  const fixed = { item_id: itemId };
  return (
    <>
      <PageTitle group="設定" note="商品マスタ › 置き場所・仕入先" title={data.name} />
      <section className="flex flex-col gap-3"><h2 className="text-xl font-bold">置き場所と定数</h2><MasterScreen master={masters["stock-location-items"]} fixed={fixed} /></section>
      <section className="flex flex-col gap-3 border-t border-line pt-6"><h2 className="text-xl font-bold">仕入先</h2><MasterScreen master={masters["supplier-items"]} fixed={fixed} /></section>
    </>
  );
}
