"use client";

import { useRouter } from "next/navigation";
import { type FormEvent, useState } from "react";
import { ErrorNotice } from "@/components/error-notice";
import { Loading } from "@/components/loading";
import { PageTitle } from "@/components/page-title";
import { Button } from "@/components/ui/button";
import { SelectField } from "@/components/ui/field";
import { useAction } from "@/features/session/use-action";
import { useLoad } from "@/features/session/use-load";
import { newId } from "@/lib/new-id";
import { createOffOrder, fetchOffOrderPage } from "./off-order-api";
import { OffOrderLineInput } from "./off-order-line";

const newLine = () => ({ key: newId(), supplierItemId: "", placementId: "", quantity: "" });

// 発注にない納品（S-08）。ここでは明細を作るだけで、在庫に入るのは次の画面で仕分完了を押したとき
export function OffOrderScreen() {
  const router = useRouter();
  const { data, error } = useLoad("off-order", fetchOffOrderPage);
  const { run, error: actionError, busy } = useAction();
  const [idempotencyKey] = useState(newId); // 送り直しても、納品は1件だけにする
  const [supplier, setSupplier] = useState("");
  const [lines, setLines] = useState(() => [newLine()]);
  if (!data) return <Loading error={error} />;

  const products = data.products.filter((it) => String(it.supplierId) === supplier);
  function submit(event: FormEvent) {
    event.preventDefault();
    void run(async () => router.push(`/receiving/${(await createOffOrder(Number(supplier), idempotencyKey, lines)).id}`));
  }
  return (
    <>
      <PageTitle group="毎日の作業" note="朝の検品" title="発注にない納品" />
      <p>その場で買った物や、急に届いた物を入れます。納品書を見て、仕入先ごとに入れてください。</p>
      <form onSubmit={submit}>
        <fieldset disabled={busy} className="flex flex-col gap-5">
          <ErrorNotice error={actionError} />
          <div className="max-w-md">
            <SelectField id="supplier" label="仕入先" value={supplier} onChange={(event) => { setSupplier(event.target.value); setLines([newLine()]); }}>
              <option value="" disabled>選んでください</option>
              {data.suppliers.map((it) => <option key={it.id} value={it.id}>{it.name}</option>)}
            </SelectField>
          </div>
          {supplier && products.length === 0 && <p className="text-danger">この仕入先の商品がありません。先に商品仕入時マスタに登録してください。</p>}
          {products.length > 0 && (
            <>
              <ul className="flex flex-col gap-2">
                {lines.map((line, index) => (
                  <OffOrderLineInput key={line.key} label={`${index + 1}品目`} line={line} products={products} onChange={(next) => setLines((now) => now.map((it) => (it.key === line.key ? { ...next, key: line.key } : it)))}
                    onRemove={lines.length > 1 ? () => setLines((now) => now.filter((it) => it.key !== line.key)) : undefined} />
                ))}
              </ul>
              <div className="flex flex-wrap gap-3"><Button variant="outline" onClick={() => setLines((now) => [...now, newLine()])}>商品を足す</Button><Button type="submit">仕分けに進む</Button></div>
            </>
          )}
        </fieldset>
      </form>
    </>
  );
}
