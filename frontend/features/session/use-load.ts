import { useRouter } from "next/navigation";
import { useCallback, useEffect, useState } from "react";
import { ApiError } from "@/lib/api/client";

type Loaded<T> = { key: string; data?: T; error?: Error };

// 画面を開いたときの読み込み。key が変わるか reload を呼ぶと、読み直す
export function useLoad<T>(key: string, load: () => Promise<T>) {
  const router = useRouter();
  const [loaded, setLoaded] = useState<Loaded<T>>({ key });
  const [version, setVersion] = useState(0);

  useEffect(() => {
    let current = true;
    load().then(
      (data) => current && setLoaded({ key, data }),
      (error) => {
        if (!current) return;
        if (error instanceof ApiError && error.status === 401) router.replace("/login");
        setLoaded((before) => ({ key, data: before.key === key ? before.data : undefined, error }));
      },
    );
    return () => {
      current = false;
    };
  }, [key, version, router]); // eslint-disable-line react-hooks/exhaustive-deps -- load は毎回作られるので key で見分ける

  const shown = loaded.key === key ? loaded : { key };
  const reload = useCallback(() => setVersion((now) => now + 1), []);
  return { data: shown.data, error: shown.error ?? null, reload };
}
