import type { ReactNode } from "react";

export function PageTitle({ group, note, title, children }: { group: string; note?: ReactNode; title: string; children?: ReactNode }) {
  return (
    <div className="flex flex-wrap items-end justify-between gap-4">
      <div>
        <p className="flex items-center gap-2 text-sm text-muted">
          <span className="shrink-0 rounded bg-selected px-2 font-bold text-primary">{group}</span>{note}
        </p>
        <h1 className="mt-0.5 text-[28px] leading-[1.4] font-bold">{title}</h1>
      </div>
      {children}
    </div>
  );
}
