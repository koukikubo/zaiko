"use client";

import { useRouter } from "next/navigation";
import type { ReactNode } from "react";
import { AppHeader } from "@/components/app-header";
import { ErrorNotice } from "@/components/error-notice";
import { Button } from "@/components/ui/button";
import { logout } from "@/features/auth/api";
import { SwitchDialog } from "@/features/operator/switch-dialog";
import { useSession } from "@/features/session/session-provider";
import { useAction } from "@/features/session/use-action";
import { AppNav } from "./app-nav";

// ログインした後の画面に共通の枠（ヘッダー・メニュー・入力担当の切り替え）
export function AppShell({ children }: { children: ReactNode }) {
  const router = useRouter();
  const { session, switching, openSwitch } = useSession();
  const { run, error } = useAction();

  return (
    <>
      <AppHeader storeName={session.store.name}>
        <div className="flex items-center gap-1.5 md:gap-3">
          <span className="hidden text-sm text-muted md:inline">端末ログイン: {session.staff.name}</span>
          <span className="flex min-h-10 items-center gap-1.5 rounded-full border border-header-line bg-white px-3 text-sm whitespace-nowrap md:px-3.5 md:text-[15px]">
            <span className="hidden sm:inline">入力担当</span> <b className={session.operator ? "" : "text-danger"}>{session.operator?.name ?? "未選択"}</b>
          </span>
          <Button variant="outline" className="min-h-11 px-3 text-sm whitespace-nowrap md:px-4 md:text-base" onClick={openSwitch}>担当を切り替え</Button>
          <button type="button" className="min-h-12 cursor-pointer px-1 text-xs whitespace-nowrap text-primary underline md:px-2 md:text-sm" onClick={() => void run(async () => { await logout(); router.replace("/login"); })}>ログアウト</button>
        </div>
      </AppHeader>
      <div className="flex flex-1 flex-col md:flex-row">
        <AppNav />
        <main className="flex min-w-0 flex-1 flex-col gap-6 px-4 py-6 md:px-8 md:py-7">
          <ErrorNotice error={error} />
          {children}
        </main>
      </div>
      {switching && <SwitchDialog />}
    </>
  );
}
