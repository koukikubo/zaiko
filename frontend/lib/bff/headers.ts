// プロキシが渡すヘッダーの許可リスト（security-threat-model.md P2・P3・P5）
const REQUEST_HEADERS = ["accept", "content-type", "origin", "x-csrf-token"];
const RESPONSE_HEADERS = ["content-type", "content-disposition", "retry-after"];
const COOKIE_PREFIX = "__Host-zaiko_";

// 送信元を名乗るヘッダー（X-Forwarded-For など）は、許可リストにないので渡らない
export function requestHeaders(source: Headers): Headers {
  const headers = pick(source, REQUEST_HEADERS);
  const cookies = (source.get("cookie") ?? "").split(";").map((it) => it.trim());
  const own = cookies.filter((it) => it.startsWith(COOKIE_PREFIX));
  if (own.length > 0) headers.set("cookie", own.join("; "));
  return headers;
}

export function responseHeaders(source: Headers): Headers {
  const headers = pick(source, RESPONSE_HEADERS);
  headers.set("cache-control", "no-store");
  for (const cookie of source.getSetCookie()) headers.append("set-cookie", cookie);
  return headers;
}

function pick(source: Headers, names: string[]): Headers {
  const headers = new Headers();
  for (const name of names) {
    const value = source.get(name);
    if (value !== null) headers.set(name, value);
  }
  return headers;
}
