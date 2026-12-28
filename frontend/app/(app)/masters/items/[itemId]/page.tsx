import { ItemDetailScreen } from "@/features/masters/item-detail-screen";

export default async function Page({ params }: PageProps<"/masters/items/[itemId]">) {
  return <ItemDetailScreen itemId={Number((await params).itemId)} />;
}
