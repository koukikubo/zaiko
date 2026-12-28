"use client";

import type { FormEvent } from "react";
import { ErrorNotice } from "@/components/error-notice";
import { Button } from "@/components/ui/button";
import { useAction } from "@/features/session/use-action";
import { ApiError } from "@/lib/api/client";
import { type Fixed, saveMaster } from "./api";
import { MasterField, readField } from "./master-field";
import type { Master, MasterRecord, Refs } from "./types";

type Props = { master: Master; record: MasterRecord | null; title: string; refs: Refs; fixed: Fixed; onSaved: () => void; onClose: () => void };

// 登録と変更の入力（record が null なら登録）
export function MasterEditor({ master, record, title, refs, fixed, onSaved, onClose }: Props) {
  const { run, error, busy } = useAction();
  const shown = master.fields.filter((it) => !(it.name in fixed) && !it.labels && !(it.type === "password" && record));
  const sent = shown.filter((it) => !(it.createOnly && record));

  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const data = new FormData(event.currentTarget);
    const values = Object.fromEntries(sent.map((it) => [it.name, readField(it, data)]));
    if (await run(() => saveMaster(master, record, record ? values : { ...values, ...fixed }))) onSaved();
  }

  return (
    <section aria-label={title} className="flex flex-col gap-5 rounded-lg border border-primary bg-white p-5">
      <h2 className="text-xl font-bold">{title}</h2>
      <ErrorNotice error={error} onReload={onSaved} />
      {!record && error instanceof ApiError && (error.status === 0 || error.status >= 500) && (
        <p className="text-warn">返事が届かなかっただけで、すでに登録できていることがあります。画面を読み込み直し、一覧になければ、もう一度登録してください。</p>
      )}
      <form method="post" onSubmit={submit} className="flex max-w-[640px] flex-col gap-5">
        {shown.map((it) => <MasterField key={it.name} field={it} record={record} refs={refs} />)}
        <div className="flex flex-wrap gap-3">
          <Button type="submit" disabled={busy}>保存</Button>
          <Button variant="outline" onClick={onClose}>やめる</Button>
        </div>
      </form>
      {record && master.Extra && <div className="border-t border-line pt-4"><master.Extra record={record} onSaved={onSaved} /></div>}
    </section>
  );
}
