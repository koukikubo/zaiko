import { isApiPath } from "./api-path";
import { requestHeaders, responseHeaders } from "./headers";
import { readBody } from "./read-body";

const TIMEOUT_MS = 30_000;

// ブラウザと Rails の間の専用プロキシ（security-threat-model.md 2章）。
// 入口を1つにまとめ、渡すものを絞る役。認証・権限・入力の検証はすべて Rails が行う。
export async function proxyToRails(request: Request): Promise<Response> {
  const { pathname, search } = new URL(request.url);
  if (!isApiPath(pathname)) return errorResponse(400, "bad_request", "リクエストの形が正しくありません。");

  const hasBody = request.method !== "GET" && request.method !== "HEAD";
  const body = hasBody ? await readBody(request) : undefined;
  if (body === null) return errorResponse(413, "payload_too_large", "送る内容が大きすぎます。");

  try {
    // 転送先のホストは設定だけで決め、リクエストからは組み立てない
    const upstream = await fetch(new URL(pathname + search, railsOrigin()), {
      method: request.method,
      headers: requestHeaders(request.headers),
      body,
      cache: "no-store",
      redirect: "manual",
      signal: AbortSignal.timeout(TIMEOUT_MS),
    });
    if (upstream.status >= 300 && upstream.status < 400) throw new Error("Rails がリダイレクトを返した");

    const content = await upstream.arrayBuffer();
    return new Response(content.byteLength > 0 ? content : null, { status: upstream.status, headers: responseHeaders(upstream.headers) });
  } catch (error) {
    console.error("Rails API への転送に失敗しました", error);
    return errorResponse(502, "bad_gateway", "サーバーにつながりませんでした。しばらくしてからやり直してください。");
  }
}

function railsOrigin(): string {
  const origin = process.env.RAILS_API_URL;
  if (!origin) throw new Error("RAILS_API_URL を設定してください");
  return origin;
}

// Rails のエラーと同じ形（architecture-policies.md 7章）
function errorResponse(status: number, code: string, message: string): Response {
  return Response.json({ error: { code, message } }, { status, headers: { "cache-control": "no-store" } });
}
