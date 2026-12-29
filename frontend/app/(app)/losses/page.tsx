import { LossScreen } from "@/features/ledger/loss-screen";

export default async function Page({ searchParams }: PageProps<"/losses">) {
  return <LossScreen placementId={Number((await searchParams).placement) || undefined} />;
}
