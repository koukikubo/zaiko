import { InputField, SelectField } from "@/components/ui/field";
import type { MasterField as Field, MasterRecord, Refs, Value } from "./types";

type Props = { field: Field; record: MasterRecord | null; refs: Refs };

// 1項目の入力欄
export function MasterField({ field, record, refs }: Props) {
  const { name, label, hint, type, maxLength } = field;
  const current = record ? record[name] : field.initial;
  const common = { id: `field-${name}`, name, label, hint, required: !field.optional, disabled: field.createOnly && record !== null };

  if (type === "checkbox") {
    return (
      <label className="flex min-h-11 items-center gap-3 font-bold">
        <input type="checkbox" name={name} defaultChecked={Boolean(current)} className="size-5" />
        <span>{label}{hint && <span className="ml-2 text-sm font-normal text-muted">{hint}</span>}</span>
      </label>
    );
  }
  if (type === "select") {
    const options = (refs[field.ref!] ?? []).filter((it) => (it.active || it.id === current) && !(name === "parent_id" && it.id === record?.id));
    return (
      <SelectField {...common} defaultValue={String(current ?? "")}>
        <option value="" disabled={!field.optional}>{field.optional ? "なし" : "選んでください"}</option>
        {options.map((it) => <option key={it.id} value={it.id}>{it.name}{!it.active && "（無効）"}</option>)}
      </SelectField>
    );
  }
  const numeric = { integer: { inputMode: "numeric", pattern: "-?[0-9]+" }, decimal: { inputMode: "decimal", pattern: "[0-9]+([.][0-9]{1,3})?" }, text: {}, password: { minLength: 8 } } as const;
  return <InputField {...common} {...numeric[type]} type={type === "password" ? "password" : "text"} maxLength={maxLength} autoComplete="off" defaultValue={String(current ?? "")} />;
}

// フォームの値を、API に送る形にする。空の任意項目は null
export function readField(field: Field, data: FormData): Value {
  if (field.type === "checkbox") return data.has(field.name);
  const text = String(data.get(field.name) ?? "").trim();
  if (text === "") return null;
  return field.type === "select" || field.type === "integer" ? Number(text) : text;
}
