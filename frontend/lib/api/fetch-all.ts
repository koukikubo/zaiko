import { api } from "./client";

type Params = Record<string, string | number | boolean | undefined>;

// 100件ずつの一覧を、続きがなくなるまで読む
export async function fetchAll<T>(name: string, params: Params = {}): Promise<T[]> {
  const found: T[] = [];
  const query = new URLSearchParams();
  for (const [key, value] of Object.entries(params)) if (value !== undefined && value !== "") query.set(key, String(value));
  for (let page: number | null = 1; page !== null; ) {
    query.set("page", String(page));
    const body: Record<string, unknown> = await api(`/${name}?${query}`);
    found.push(...(body[name.split("/").at(-1)!] as T[]));
    page = (body.next_page as number | null | undefined) ?? null;
  }
  return found;
}
