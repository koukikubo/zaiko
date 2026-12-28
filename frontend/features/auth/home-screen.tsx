"use client";

import { useRouter } from "next/navigation";
import { useEffect, useState } from "react";
import { AppHeader } from "@/components/app-header";
import { Button } from "@/components/ui/button";
import { ApiError } from "@/lib/api/client";
import { fetchSession, logout, type Session } from "./api";

// ログインの確認用の仮のホーム。S-02 のホームは #49 で作る
export function HomeScreen() {
  const router = useRouter();
  const [session, setSession] = useState<Session | null>(null);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    fetchSession().then(setSession, (cause) => {
      if (cause instanceof ApiError && cause.status === 401) router.replace("/login");
      else setError(cause.message);
    });
  }, [router]);

  async function leave() {
    try {
      await logout();
      router.replace("/login");
    } catch (cause) {
      setError((cause as Error).message);
    }
  }

  return (
    <>
      <AppHeader storeName={session?.store.name}>
        {session && (
          <div className="flex items-center gap-4">
            <span>端末: {session.staff.name}</span>
            <Button variant="outline" onClick={() => void leave()}>ログアウト</Button>
          </div>
        )}
      </AppHeader>
      <main className="flex-1 px-6 py-10">
        {error && <p role="alert" className="text-danger">{error}</p>}
        {!session && !error && <p role="status">読み込み中…</p>}
        {session && <h1 className="text-[28px] font-bold">ログインしました</h1>}
      </main>
    </>
  );
}
