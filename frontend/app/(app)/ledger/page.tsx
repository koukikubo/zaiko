import { LedgerScreen } from "@/features/ledger/ledger-screen";

const text = (value: string | string[] | undefined) => (typeof value === "string" ? value : "");

// 条件の違うリンクから来たら、絞り込みも作り直す
export default async function Page({ searchParams }: PageProps<"/ledger">) {
  const { item, location, type } = await searchParams;
  const initial = { item_id: text(item), stock_location_id: text(location), entry_type: text(type) };
  return <LedgerScreen key={JSON.stringify(initial)} initial={initial} />;
}
