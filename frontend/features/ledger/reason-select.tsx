import { SelectField } from "@/components/ui/field";
import type { CodeValue } from "@/features/daily/code-values";

type Props = { reasons: CodeValue[]; typeName: string; value: string; onChange: (value: string) => void };

// 理由の選択。選択肢がまだないときは、どこで登録するかを伝える
export function ReasonSelect({ reasons, typeName, value, onChange }: Props) {
  return (
    <>
      <SelectField id="reason" label="理由" value={value} onChange={(event) => onChange(event.target.value)}>
        <option value="" disabled>選んでください</option>
        {reasons.map((it) => <option key={it.id} value={it.id}>{it.name}</option>)}
      </SelectField>
      {reasons.length === 0 && <p className="text-sm text-danger">理由の選択肢がありません。基本コードマスタの「{typeName}」に登録してください。</p>}
    </>
  );
}
