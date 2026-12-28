import { fetchCodeValues } from "@/features/daily/code-values";
import { api } from "@/lib/api/client";
import { fetchAll } from "@/lib/api/fetch-all";
import type { Master, MasterRecord, Option, RefName, Refs, Value } from "./types";

export type Fixed = Record<string, number>;

export async function fetchMaster(master: Master, fixed: Fixed, includeInactive: boolean) {
  const names = [...new Set(master.fields.flatMap((it) => it.ref ?? []))];
  const [records, ...refs] = await Promise.all([
    fetchAll<MasterRecord>(master.path, { ...fixed, include_inactive: includeInactive || undefined }),
    ...names.map((it) => fetchRef(it, master)),
  ]);
  return { records, refs: Object.fromEntries(names.map((name, index) => [name, refs[index]])) as Refs };
}

// 無効にした物も読む。過去に選んだ物の名前を出すため
async function fetchRef(name: RefName, master: Master): Promise<Option[]> {
  if (name === "UNIT" || name === "LOCATION_TYPE" || name === "ORDER_METHOD") return fetchCodeValues(name, true);
  const found = await fetchAll<Option & { parent_id?: number | null }>(name === "siblings" ? master.path : name, { include_inactive: true });
  if (name !== "item_categories") return found;
  const fullName = (it: (typeof found)[number]): string => {
    const parent = found.find((other) => other.id === it.parent_id);
    return parent ? `${fullName(parent)} › ${it.name}` : it.name;
  };
  return found.map((it) => ({ ...it, name: fullName(it) }));
}

export const saveMaster = (master: Master, record: MasterRecord | null, values: Record<string, Value>) =>
  record
    ? api(`/${master.path}/${record.id}`, { method: "PATCH", body: { ...values, ...(record.lock_version !== undefined && { lock_version: record.lock_version }) } })
    : api(`/${master.path}`, { method: "POST", body: values });

// 専用の操作（役割の変更など）。版も送る
export const actOnMaster = (path: string, record: MasterRecord, action: string, body: Record<string, Value> = {}) =>
  api(`/${path}/${record.id}/${action}`, { method: "POST", body: { ...body, lock_version: record.lock_version } });
