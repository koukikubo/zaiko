"use client";

import { type FormEvent, useState } from "react";
import { ErrorNotice } from "@/components/error-notice";
import { Button } from "@/components/ui/button";
import { InputField } from "@/components/ui/field";
import { useSession } from "@/features/session/session-provider";
import { useAction } from "@/features/session/use-action";
import { setPin } from "./api";

const pinInput = { type: "password", inputMode: "numeric", pattern: "[0-9]{4,6}", minLength: 4, maxLength: 6, autoComplete: "off" } as const;

// 自分の PIN を決める。カンプにはないが、PIN がないと入力担当に切り替えられない
export function PinForm() {
  const { session } = useSession();
  const { run, error, setError, busy } = useAction();
  const [doneFor, setDoneFor] = useState<string | null>(null);
  const operator = session.operator;

  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const form = event.currentTarget;
    const data = new FormData(form);
    setDoneFor(null);
    if (data.get("pin") !== data.get("again")) return setError(new Error("2回のPINが違います。同じ番号を入れてください。"));
    const done = await run(() => setPin(String(data.get("password")), String(data.get("pin"))));
    if (!done) return;
    form.reset();
    setDoneFor(operator?.name ?? "");
  }

  return (
    <form method="post" onSubmit={submit} className="flex max-w-[520px] flex-col gap-6">
      <div>
        <h1 className="text-[28px] font-bold">自分のPINを決める</h1>
        <p className="text-sub">{operator ? `${operator.name}さんのPINを決めます。` : "先に入力担当を選んでください。"}ほかの人は、自分のパスワードでログインしてから決めてください。</p>
      </div>
      <ErrorNotice error={error} />
      {doneFor && <p role="status" className="text-success">{doneFor}さんのPINを決めました。</p>}
      <InputField id="password" name="password" type="password" autoComplete="off" label="パスワード" hint="本人か確かめるため、ログインのパスワードを入れます" />
      <InputField id="pin" name="pin" label="新しいPIN" hint="数字4〜6桁" {...pinInput} />
      <InputField id="again" name="again" label="もう一度" {...pinInput} />
      <Button type="submit" disabled={busy || !operator} className="self-start">PINを決める</Button>
    </form>
  );
}
