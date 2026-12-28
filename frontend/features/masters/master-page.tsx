"use client";

import { PageTitle } from "@/components/page-title";
import { codeTypes, type MasterName, masters } from "./definitions";
import { MasterScreen } from "./master-screen";

// 定義には関数が入るので、サーバーからは名前だけを受け取る
export function MasterPage({ name }: { name: MasterName | "codes" }) {
  const master = name === "codes" ? codeTypes : masters[name];
  return (
    <>
      <PageTitle group="設定" note="マスタ管理" title={master.title} />
      <MasterScreen master={master} />
    </>
  );
}
