import { ReceiptScreen } from "@/features/receiving/receipt-screen";

export default async function Page({ params }: PageProps<"/receiving/[receiptId]">) {
  return <ReceiptScreen receiptId={Number((await params).receiptId)} />;
}
