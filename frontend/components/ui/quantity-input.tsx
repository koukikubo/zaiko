import { formatQuantity, sum } from "@/lib/quantity";

type Props = {
  label: string;
  unit: string;
  value: string;
  onChange: (value: string) => void;
  base?: string; // 空のときに −／＋ を押したら、この数から始める
  decimals?: number;
  disabled?: boolean;
  required?: boolean;
};

const stepClass = "size-12 shrink-0 cursor-pointer rounded-lg border border-primary bg-white text-xl font-bold text-primary disabled:cursor-not-allowed disabled:opacity-50";
const toHalfWidth = (text: string) => text.normalize("NFKC").replace("。", ".").trim();
const NUMBER = /^([0-9]+[.]?[0-9]*)?$/; // 「1,000」などは別の数に化けるので受け取らない

// 数の入力欄。指でも直しやすいよう −／＋ を付ける（要件 8.1・S-15）
export function QuantityInput({ label, unit, value, onChange, base = "0", decimals = 3, disabled, required }: Props) {
  const step = (change: number) => onChange(String(Math.max(0, Number(sum([value || base, change])))));
  const accept = (text: string) => NUMBER.test(text) && onChange(text);
  const pattern = decimals > 0 ? `[0-9]+([.][0-9]{1,${decimals}})?` : "[0-9]+";

  return (
    <div className="flex items-center gap-1.5">
      <button type="button" className={stepClass} aria-label={`${label}を1減らす`} disabled={disabled} onClick={() => step(-1)}>−</button>
      <input required={required} aria-label={label} inputMode="decimal" autoComplete="off" pattern={pattern} title={decimals > 0 ? `小数は${decimals}桁までです` : "整数で入れてください"}
        value={value} placeholder={formatQuantity(base)} disabled={disabled} onChange={(event) => accept(toHalfWidth(event.target.value))}
        className="h-12 w-20 rounded-lg border border-muted bg-white px-2 text-right text-base invalid:border-2 invalid:border-danger disabled:bg-side" />
      <button type="button" className={stepClass} aria-label={`${label}を1増やす`} disabled={disabled} onClick={() => step(1)}>＋</button>
      <span className="min-w-6 text-[15px]">{unit}</span>
    </div>
  );
}
