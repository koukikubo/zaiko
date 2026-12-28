"use client";

import { useState } from "react";
import { ErrorNotice } from "@/components/error-notice";
import { Loading } from "@/components/loading";
import { Button } from "@/components/ui/button";
import { useSession } from "@/features/session/session-provider";
import { useLoad } from "@/features/session/use-load";
import { type Fixed, fetchMaster } from "./api";
import { MasterEditor } from "./master-editor";
import { MasterTable, recordName } from "./master-table";
import type { Master, MasterRecord } from "./types";

const NONE: Fixed = {};

// マスタの一覧・検索・登録・変更に共通の画面。fixed は絞り込み（例: ある商品の置き場所だけ）
export function MasterScreen({ master, fixed = NONE }: { master: Master; fixed?: Fixed }) {
  const { session } = useSession();
  const [includeInactive, setIncludeInactive] = useState(false);
  const [text, setText] = useState("");
  const [editing, setEditing] = useState<MasterRecord | "new" | null>(null);
  const { data, error, reload } = useLoad(`${master.path}-${JSON.stringify(fixed)}-${includeInactive}`, () => fetchMaster(master, fixed, includeInactive));
  if (!data) return <Loading error={error} />;

  const { records, refs } = data;
  const canEdit = session.operator?.role === "manager"; // 見せ方だけ。守るのはサーバー
  const fixedNames = Object.keys(fixed);
  const nameOf = (it: MasterRecord) => recordName(master, it, refs, fixedNames);
  const word = text.trim();
  const found = records.filter((it) => nameOf(it).includes(word) || String(it.name_kana ?? "").startsWith(word));
  const close = () => setEditing(null);

  return (
    <div className="flex flex-col gap-4">
      <p className="text-sub">{master.description}</p>
      {!canEdit && <p className="text-sm text-sub">変更できるのは管理者だけです。管理者が入力担当になると、登録と変更ができます。</p>}
      <ErrorNotice error={error} />
      <div className="flex flex-wrap items-end gap-4">
        <label className="flex flex-col gap-1 text-sm font-bold">名前・よみがなで探す
          <input type="search" value={text} onChange={(event) => setText(event.target.value)} className="h-12 w-64 rounded-lg border border-muted bg-white px-3.5 text-base font-normal" />
        </label>
        <label className="flex min-h-12 items-center gap-2"><input type="checkbox" className="size-5" checked={includeInactive} onChange={(event) => setIncludeInactive(event.target.checked)} />無効も表示</label>
        {canEdit && <Button className="sm:ml-auto" onClick={() => setEditing("new")}>{master.noun}を追加</Button>}
      </div>
      {editing && (
        <MasterEditor key={editing === "new" ? "new" : `${editing.id}-${editing.lock_version}`} master={master} refs={refs} fixed={fixed} record={editing === "new" ? null : editing}
          title={editing === "new" ? `${master.noun}を追加` : `${nameOf(editing)}を直す`} onSaved={() => { close(); reload(); }} onClose={close} />
      )}
      {found.length > 0 ? <MasterTable master={master} records={found} refs={refs} fixedNames={fixedNames} canEdit={canEdit} onEdit={setEditing} /> : <p>{word ? "見つかりません。" : `${master.noun}はまだありません。`}</p>}
    </div>
  );
}
