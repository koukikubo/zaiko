import Link from "next/link";
import type { fetchDaily } from "@/features/daily/api";

type Location = Awaited<ReturnType<typeof fetchDaily>>["locations"][number];
const chip = "inline-flex min-h-11 items-center rounded-full px-4 text-[15px] whitespace-nowrap";
const labels = { confirmed: "確認済み", draft: "入力中" };

// チェックする場所を順に並べる（カンプ Night・NightPhone）。最後は発注の確認
export function NightSteps({ locations, current }: { locations: Location[]; current?: number | "order" }) {
  return (
    <ol aria-label="チェックする場所" className="flex gap-1.5 overflow-x-auto p-1.5">
      {locations.map((it) => (
        <li key={it.id}>
          <Link href={`/night/${it.id}`} aria-current={it.id === current ? "step" : undefined}
            className={`${chip} ${it.id === current ? "bg-primary font-bold text-white" : it.status === "confirmed" ? "bg-success-bg text-success" : "bg-side text-sub"}`}>
            {it.name} {it.status ? labels[it.status] : "未確認"}
          </Link>
        </li>
      ))}
      <li>
        <Link href="/night/order" aria-current={current === "order" ? "step" : undefined} className={`${chip} ${current === "order" ? "bg-primary font-bold text-white" : "bg-side text-sub"}`}>発注の確認</Link>
      </li>
    </ol>
  );
}
