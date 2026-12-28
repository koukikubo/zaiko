import type { ReactNode } from "react";

export function AppHeader({ storeName, children }: { storeName?: string; children?: ReactNode }) {
  return (
    <header className="flex min-h-16 flex-wrap items-center justify-between gap-3 border-b border-header-line bg-header px-6 py-2">
      <div className="flex items-baseline gap-3">
        <span className="text-[22px] font-bold tracking-[.08em] text-primary">ZAIKO</span>
        <span className="text-sm text-muted">{storeName ? `${storeName} 在庫管理` : "在庫管理"}</span>
      </div>
      {children}
    </header>
  );
}
