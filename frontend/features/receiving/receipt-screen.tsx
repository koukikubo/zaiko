"use client";

import { useRouter } from "next/navigation";
import { ErrorNotice } from "@/components/error-notice";
import { Loading } from "@/components/loading";
import { PageTitle } from "@/components/page-title";
import { useLoad } from "@/features/session/use-load";
import { fetchReceiptPage } from "./api";
import { ReceiptForm } from "./receipt-form";

// 1つの仕入先の検品・仕分け（S-16）
export function ReceiptScreen({ receiptId }: { receiptId: number }) {
  const router = useRouter();
  const { data, error, reload } = useLoad(`receipt-${receiptId}`, () => fetchReceiptPage(receiptId));
  if (!data) return <Loading error={error} />;

  const { receipt, reasons } = data;
  return (
    <>
      <PageTitle group="毎日の作業" note={receipt.purchase_order_id ? "朝の検品" : "朝の検品 ・ 発注にない納品"} title={receipt.supplier.name} />
      <ErrorNotice error={error} />
      <ReceiptForm key={receipt.lock_version} receipt={receipt} reasons={reasons} onReload={reload} onCompleted={() => router.push("/receiving")} />
    </>
  );
}
