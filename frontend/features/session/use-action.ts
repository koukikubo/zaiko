import { useRouter } from "next/navigation";
import { useRef, useState } from "react";
import { ApiError } from "@/lib/api/client";
import { useSession } from "./session-provider";

// 保存などの操作に共通の動き。二度押しを防ぎ、失敗の理由を画面（ErrorNotice）に渡す。成功したら true
export function useAction() {
  const router = useRouter();
  const { setOperator, openSwitch } = useSession();
  const [error, setError] = useState<Error | null>(null);
  const [busy, setBusy] = useState(false);
  const running = useRef(false); // busy は描き直すまで変わらないので、続けて押された分はこちらで止める

  async function run(work: () => Promise<unknown>) {
    if (running.current) return false;
    running.current = true;
    setBusy(true);
    setError(null);
    try {
      await work();
      return true;
    } catch (cause) {
      setError(cause instanceof Error ? cause : new Error("うまくいきませんでした。"));
      if (cause instanceof ApiError && cause.status === 401) router.replace("/login");
      if (cause instanceof ApiError && cause.code === "operator_required") {
        setOperator(null);
        openSwitch();
      }
      return false;
    } finally {
      running.current = false;
      setBusy(false);
    }
  }

  return { run, error, setError, busy };
}
