"use client";

import { type FormEvent } from "react";
import { ErrorNotice } from "@/components/error-notice";
import { Button } from "@/components/ui/button";
import { InputField } from "@/components/ui/field";
import { actOnMaster } from "@/features/masters/api";
import type { ExtraProps, Value } from "@/features/masters/types";
import { useSession } from "@/features/session/session-provider";
import { useAction } from "@/features/session/use-action";

// スタッフの役割・パスワード・有効（S-14）。ふつうの変更とは分け、押した操作だけを送る
export function StaffActions({ record, onSaved }: ExtraProps) {
  const { session } = useSession();
  const { run, error, busy } = useAction();
  const isSelf = session.operator?.id === record.id;
  const act = async (action: string, body?: Record<string, Value>) => {
    if (await run(() => actOnMaster("staffs", record, action, body))) onSaved();
  };
  function reset(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    void act("reset_password", { password: String(new FormData(event.currentTarget).get("password")) });
  }

  if (isSelf) return <p className="text-sm text-sub">自分自身の役割・パスワードは変えられません。無効にすることもできません。ほかの管理者に頼んでください。</p>;
  return (
    <div className="flex max-w-[640px] flex-col gap-5">
      <ErrorNotice error={error} onReload={onSaved} />
      <div className="flex flex-wrap gap-3">
        <Button variant="outline" disabled={busy} onClick={() => void act("change_role", { role: record.role === "manager" ? "staff" : "manager" })}>{record.role === "manager" ? "一般スタッフにする" : "管理者にする"}</Button>
        <Button variant="outline" disabled={busy} onClick={() => void act(record.active ? "deactivate" : "reactivate")}>{record.active ? "無効にする" : "有効に戻す"}</Button>
      </div>
      <form method="post" onSubmit={reset} className="flex flex-col items-start gap-3">
        <InputField id="new-password" name="password" type="password" minLength={8} autoComplete="new-password" label="新しいパスワード" hint="8文字以上。忘れたときに決め直します。ログイン中の端末は、いったんログアウトになります" />
        <Button type="submit" variant="outline" disabled={busy}>パスワードを決め直す</Button>
      </form>
    </div>
  );
}
