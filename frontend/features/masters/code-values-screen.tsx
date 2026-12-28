"use client";

import { Loading } from "@/components/loading";
import { PageTitle } from "@/components/page-title";
import { useLoad } from "@/features/session/use-load";
import { api } from "@/lib/api/client";
import { codeValues } from "./definitions";
import { MasterScreen } from "./master-screen";

// 基本コードの選択肢（S-13e）
export function CodeValuesScreen({ typeId }: { typeId: number }) {
  const { data, error } = useLoad(`code-type-${typeId}`, async () => (await api<{ code_type: { name: string } }>(`/code_types/${typeId}`)).code_type);
  if (!data) return <Loading error={error} />;
  return (
    <>
      <PageTitle group="設定" note="基本コードマスタ › 選択肢" title={data.name} />
      <MasterScreen master={codeValues(typeId, data.name)} />
    </>
  );
}
