"use client";

import { useRouter } from "next/navigation";
import { createContext, type ReactNode, useContext, useEffect, useRef, useState } from "react";
import { fetchSession, type Session, type Staff } from "@/features/auth/api";
import { ApiError, lastUsedAt } from "@/lib/api/client";

const OPERATOR_IDLE_MS = 10 * 60_000;

type Value = {
  session: Session;
  setOperator: (operator: Staff | null) => void;
  switching: boolean;
  openSwitch: () => void;
  closeSwitch: () => void;
};
const SessionContext = createContext<Value | null>(null);

export function useSession() {
  const value = useContext(SessionContext);
  if (!value) throw new Error("SessionProvider の中で使ってください");
  return value;
}

// ログインの状態を1回だけ読み、中の画面で共有する。権限を決めるのはサーバーで、ここは見せ方だけに使う
export function SessionProvider({ children }: { children: ReactNode }) {
  const router = useRouter();
  const [session, setSession] = useState<Session | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [switching, setSwitching] = useState(false);
  const tabs = useRef<BroadcastChannel | null>(null);
  const showOperator = (operator: Staff | null) => setSession((now) => now && { ...now, operator });
  const setOperator = (operator: Staff | null) => {
    showOperator(operator);
    tabs.current?.postMessage(operator);
  };

  // 入力担当はタブで共通。別のタブで切り替えたら、記録される人と表示がずれないよう合わせる
  useEffect(() => {
    const channel = new BroadcastChannel("zaiko:operator");
    channel.onmessage = (event: MessageEvent<Staff | null>) => showOperator(event.data);
    tabs.current = channel;
    return () => channel.close();
  }, []);

  useEffect(() => {
    fetchSession().then(setSession, (cause) => {
      if (cause instanceof ApiError && cause.status === 401) router.replace("/login");
      else setError(cause.message);
    });
  }, [router]);

  useEffect(() => {
    const timer = setInterval(() => {
      if (Date.now() - lastUsedAt() >= OPERATOR_IDLE_MS) setSession((now) => (now?.operator ? { ...now, operator: null } : now));
    }, 10_000);
    return () => clearInterval(timer);
  }, []);

  if (error) return <p role="alert" className="p-6 text-danger">{error}</p>;
  if (!session) return <p role="status" className="p-6">読み込み中…</p>;
  const value = { session, setOperator, switching, openSwitch: () => setSwitching(true), closeSwitch: () => setSwitching(false) };
  return <SessionContext value={value}>{children}</SessionContext>;
}
