// 画面から API を呼ぶ共通の入口。必ず同じオリジンの専用プロキシを通る
type ErrorBody = { error?: { code?: string; message?: string; details?: unknown } };

export class ApiError extends Error {
  constructor(readonly status: number, readonly code: string, message: string, readonly details?: unknown) {
    super(message);
  }
}

// ログイン中の合い言葉（CSRF トークン）。保存せず、メモリーにだけ持つ
let csrfToken: string | null = null;
export const setCsrfToken = (token: string | null) => {
  csrfToken = token;
};

// 最後に API を使えた時刻。サーバーは、ここから10分で入力担当を未選択に戻す
// 期限はタブで共通なので、時刻だけをタブの間で共有する
const USED_AT = "zaiko:used-at";
export const lastUsedAt = () => Number(localStorage.getItem(USED_AT) ?? 0);

export async function api<T>(path: string, { method = "GET", body }: { method?: string; body?: unknown } = {}): Promise<T> {
  const headers: Record<string, string> = { Accept: "application/json" };
  if (body !== undefined) headers["Content-Type"] = "application/json";
  if (method !== "GET" && csrfToken) headers["X-CSRF-Token"] = csrfToken;

  let response: Response;
  try {
    response = await fetch(`/api/v1${path}`, { method, headers, body: body === undefined ? undefined : JSON.stringify(body) });
  } catch {
    throw new ApiError(0, "network", "通信できませんでした。電波を確かめて、やり直してください。");
  }
  if (response.ok) localStorage.setItem(USED_AT, String(Date.now()));
  if (response.status === 204) return undefined as T;

  const json: unknown = await response.json().catch(() => null);
  if (response.ok) return json as T;
  const error = (json as ErrorBody | null)?.error;
  throw new ApiError(response.status, error?.code ?? "unknown", error?.message ?? "うまくいきませんでした。やり直してください。", error?.details);
}
