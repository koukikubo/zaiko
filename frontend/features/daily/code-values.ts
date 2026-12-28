import { fetchAll } from "@/lib/api/fetch-all";

export type CodeValue = { id: number; name: string; active: boolean; decimal_places: number | null };

// 基本コード（UNIT など）の選択肢
export async function fetchCodeValues(code: string, includeInactive = false): Promise<CodeValue[]> {
  const type = (await fetchAll<{ id: number; code: string }>("code_types")).find((it) => it.code === code);
  return type ? fetchAll<CodeValue>(`code_types/${type.id}/code_values`, { include_inactive: includeInactive || undefined }) : [];
}
