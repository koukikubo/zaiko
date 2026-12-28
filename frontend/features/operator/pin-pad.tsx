export const PIN_MIN = 4;
export const PIN_MAX = 6;

const keyClass = "h-14 cursor-pointer rounded-lg border border-line bg-white text-[22px] font-medium hover:bg-header";

// 数字のボタンで PIN を入れる（カンプ「担当の切り替え」）。PIN は 4〜6 桁
export function PinPad({ value, onChange }: { value: string; onChange: (pin: string) => void }) {
  const add = (digit: string) => value.length < PIN_MAX && onChange(value + digit);

  return (
    <div className="flex w-full max-w-[252px] flex-col items-center gap-3.5">
      <div role="img" aria-label={`${value.length}桁入力済み`} className="flex gap-3.5">
        {Array.from({ length: Math.max(PIN_MIN, value.length) }, (_, i) => (
          <span key={i} className={`size-5 rounded-full ${i < value.length ? "bg-primary" : "border-2 border-muted"}`} />
        ))}
      </div>
      <div className="grid w-full grid-cols-3 gap-2.5">
        {["1", "2", "3", "4", "5", "6", "7", "8", "9"].map((digit) => (
          <button key={digit} type="button" className={keyClass} onClick={() => add(digit)}>{digit}</button>
        ))}
        <button type="button" className={`${keyClass} col-start-2`} onClick={() => add("0")}>0</button>
        <button type="button" aria-label="1つ消す" className={keyClass} onClick={() => onChange(value.slice(0, -1))}>←</button>
      </div>
    </div>
  );
}
