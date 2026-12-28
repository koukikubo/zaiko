import Link from "next/link";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { formatQuantity } from "@/lib/quantity";
import type { Master, MasterField, MasterRecord, Refs } from "./types";

type Props = { master: Master; records: MasterRecord[]; refs: Refs; fixedNames: string[]; canEdit: boolean; onEdit: (record: MasterRecord) => void };
const cell = "border-b border-line px-2.5 py-2.5 text-left align-middle whitespace-nowrap md:whitespace-normal";

export function display(field: MasterField, record: MasterRecord, refs: Refs) {
  const value = record[field.name];
  if (value === null || value === undefined || value === "") return "—";
  if (field.labels) return field.labels[String(value)] ?? "—";
  if (field.type === "checkbox") return value ? "○" : "—";
  if (field.type === "select") return refs[field.ref!]?.find((it) => it.id === value)?.name ?? "—";
  return field.type === "decimal" ? formatQuantity(String(value)) : String(value);
}
export const recordName = (master: Master, record: MasterRecord, refs: Refs, fixedNames: string[]) =>
  master.nameFields.filter((it) => !fixedNames.includes(it)).map((name) => display(master.fields.find((it) => it.name === name)!, record, refs)).join("・");

export function MasterTable({ master, records, refs, fixedNames, canEdit, onEdit }: Props) {
  const fields = master.fields.filter((it) => !it.hidden && it.type !== "password" && !fixedNames.includes(it.name));
  return (
    <div className="overflow-x-auto rounded-lg border border-line bg-white">
      <table className="w-full border-separate border-spacing-0 text-[15px]">
        <thead className="bg-side text-sm">
          <tr>{fields.map((it) => <th key={it.name} scope="col" className={cell}>{it.label}</th>)}<th scope="col" className={cell}>状態</th><th scope="col" className={cell}>操作</th></tr>
        </thead>
        <tbody>
          {records.map((record) => (
            <tr key={record.id}>
              {fields.map((it, index) => <td key={it.name} className={`${cell} ${index === 0 ? "font-bold" : ""}`}>{display(it, record, refs)}</td>)}
              <td className={cell}>{record.active === false ? <Badge tone="muted">無効</Badge> : record.is_primary ? <Badge tone="success">★ 通常</Badge> : "有効"}</td>
              <td className={cell}>
                <div className="flex items-center gap-3 whitespace-nowrap">
                  {canEdit && <Button variant="outline" className="min-h-11 px-4" aria-label={`${recordName(master, record, refs, fixedNames)}を直す`} onClick={() => onEdit(record)}>直す</Button>}
                  {master.detail && <Link href={master.detail.href(record.id)} className="font-bold text-primary underline">{master.detail.label}</Link>}
                </div>
              </td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}
