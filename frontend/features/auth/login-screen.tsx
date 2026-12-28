"use client";

import { useCallback, useEffect, useState } from "react";
import { Button } from "@/components/ui/button";
import { ApiError } from "@/lib/api/client";
import { fetchLoginStaffs, type LoginStaff } from "./api";
import { DeviceForm } from "./device-form";
import { LoginForm } from "./login-form";

type State = { kind: "loading" } | { kind: "unregistered" } | { kind: "failed"; message: string } | { kind: "ready"; staffs: LoginStaff[] };

// 登録した端末ならスタッフの一覧が返る。401 なら、まだ登録していない端末
async function loadState(): Promise<State> {
  try {
    return { kind: "ready", staffs: await fetchLoginStaffs() };
  } catch (error) {
    if (error instanceof ApiError && error.status === 401) return { kind: "unregistered" };
    return { kind: "failed", message: error instanceof Error ? error.message : "読み込めませんでした。" };
  }
}

export function LoginScreen() {
  const [state, setState] = useState<State>({ kind: "loading" });
  const reload = useCallback(() => loadState().then(setState), []);
  useEffect(() => {
    void reload();
  }, [reload]);

  if (state.kind === "loading") return <p role="status">読み込み中…</p>;
  if (state.kind === "failed") {
    return (
      <div className="flex flex-col items-center gap-4">
        <p role="alert">{state.message}</p>
        <Button variant="outline" onClick={() => void reload()}>もう一度読み込む</Button>
      </div>
    );
  }
  return state.kind === "ready" ? <LoginForm staffs={state.staffs} /> : <DeviceForm onRegistered={reload} />;
}
