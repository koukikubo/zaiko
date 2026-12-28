"use client";

import { type FormEvent, type ReactNode, useState } from "react";
import { Button } from "@/components/ui/button";

type Props = { title: string; description: string; submitLabel: string; note: string; onSubmit: (data: FormData) => Promise<void>; children: ReactNode };

// ログインと端末の登録で共通の枠（カンプ S-01）
export function AuthForm({ title, description, submitLabel, note, onSubmit, children }: Props) {
  const [error, setError] = useState<string | null>(null);
  const [sending, setSending] = useState(false);

  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setSending(true);
    setError(null);
    try {
      await onSubmit(new FormData(event.currentTarget));
    } catch (cause) {
      setError(cause instanceof Error ? cause.message : "うまくいきませんでした。");
      setSending(false);
    }
  }

  return (
    <form method="post" onSubmit={submit} className="flex w-full max-w-[520px] flex-col gap-6 rounded-lg border border-line bg-white px-5 py-8 sm:px-11 sm:py-10">
      <div>
        <h1 className="text-[28px] leading-[1.4] font-bold">{title}</h1>
        <p className="mt-2 text-sub">{description}</p>
      </div>
      {error && <p role="alert" className="rounded-lg border border-danger px-4 py-3 text-danger">{error}</p>}
      {children}
      <Button type="submit" disabled={sending} className="w-full">{sending ? "送信中…" : submitLabel}</Button>
      <p className="border-t border-line pt-4 text-sm text-sub">{note}</p>
    </form>
  );
}
