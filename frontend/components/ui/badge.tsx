import type { ReactNode } from "react";

const tones = { success: "border-success text-success", warn: "border-warn text-warn", danger: "border-danger text-danger", muted: "border-muted text-sub" };

// 状態は色だけでなく、必ず文字でも伝える
export function Badge({ tone, children }: { tone: keyof typeof tones; children: ReactNode }) {
  return <span className={`inline-flex min-h-6.5 items-center rounded-md border bg-white px-2 text-[13px] font-bold whitespace-nowrap ${tones[tone]}`}>{children}</span>;
}
