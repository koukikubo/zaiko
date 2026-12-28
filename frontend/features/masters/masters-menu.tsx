import Link from "next/link";
import { PageTitle } from "@/components/page-title";
import { codeTypes, masters } from "./definitions";

const cards = [
  ...Object.entries(masters).map(([name, it]) => ({ href: `/masters/${name}`, ...it })), { href: "/masters/codes", ...codeTypes },
  { href: "/masters/store", title: "店舗の設定", description: "営業日の区切り・定休日・数量の小数の決まりです。" },
];

// マスタの入口（S-13）
export function MastersMenu() {
  return (
    <>
      <PageTitle group="設定" note="管理者だけが変更できます" title="マスタ管理" />
      <p>変更したい項目を選んでください。マスタは削除せず「無効」にします（過去の記録が使っているため）。</p>
      <ul className="grid gap-3 sm:grid-cols-2 xl:grid-cols-3">
        {cards.map(({ href, title, description }) => (
          <li key={href} className="relative flex flex-col gap-1.5 rounded-lg border border-line bg-white p-4 hover:bg-selected">
            <Link href={href} className="text-lg font-bold text-primary after:absolute after:inset-0">{title}</Link>
            <p className="text-sm text-sub">{description}</p>
          </li>
        ))}
      </ul>
    </>
  );
}
