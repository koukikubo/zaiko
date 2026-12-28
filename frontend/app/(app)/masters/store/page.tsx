import { PageTitle } from "@/components/page-title";
import { StoreScreen } from "@/features/masters/store-screen";

export default function Page() {
  return (
    <>
      <PageTitle group="設定" note="マスタ管理" title="店舗の設定" />
      <StoreScreen />
    </>
  );
}
