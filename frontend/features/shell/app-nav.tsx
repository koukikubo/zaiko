"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";

// 今ある画面だけを出す。画面ができたら足す
const groups = [
  { title: "見る", links: [["/", "ホーム"], ["/stocks", "在庫照会"], ["/ledger", "在庫の出入り"], ["/proof-list", "伝票プルーフリスト"]] },
  { title: "毎日の作業", links: [["/receiving", "朝の検品"], ["/sorting", "仕分け表"], ["/night", "夜の在庫チェック・発注"], ["/losses", "ロス登録"]] },
  { title: "設定", links: [["/masters", "マスタ"], ["/staff", "スタッフ・権限"], ["/pin", "自分のPIN"]] },
] as const;

export function AppNav() {
  const pathname = usePathname();
  const isCurrent = (href: string) => (href === "/" ? pathname === "/" : pathname === href || pathname.startsWith(`${href}/`));

  return (
    <nav aria-label="メニュー" className="flex gap-1 overflow-x-auto border-line bg-side p-2 md:w-60 md:shrink-0 md:flex-col md:border-r md:px-3 md:pb-6">
      {groups.map(({ title, links }) => (
        <div key={title} className="flex shrink-0 gap-1 md:flex-col md:gap-0.5">
          <p className="hidden px-3 pt-3.5 pb-1 text-[13px] font-bold text-primary md:block">{title}</p>
          {links.map(([href, label]) => (
            <Link key={href} href={href} aria-current={isCurrent(href) ? "page" : undefined}
              className="flex min-h-11 shrink-0 items-center rounded-lg px-3 text-[15px] aria-[current=page]:bg-white aria-[current=page]:font-bold aria-[current=page]:text-primary aria-[current=page]:shadow-[inset_4px_0_0_var(--color-primary),0_0_0_1px_var(--color-line)]">
              {label}
            </Link>
          ))}
        </div>
      ))}
    </nav>
  );
}
