import type { ReactNode } from "react";

export function AppHeader({ storeName, children }: { storeName?: string; children?: ReactNode }) {
  return (
    <header className="flex min-h-14 flex-wrap items-center justify-between gap-x-3 gap-y-1 border-b border-header-line bg-header px-3.5 py-1.5 md:min-h-16 md:px-6 md:py-2">
      <div className="flex items-baseline gap-3">
        <span className="text-lg md:text-[22px] font-bold tracking-[.08em] text-primary">ZAIKO</span>
        <span className="hidden text-sm text-muted sm:inline">{storeName ? `${storeName} 在庫管理` : "在庫管理"}</span>
      </div>
      {children}
    </header>
  );
}
