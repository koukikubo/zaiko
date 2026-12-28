"use client";

import { ErrorNotice } from "@/components/error-notice";
import { Button } from "@/components/ui/button";
import { useAction } from "@/features/session/use-action";
import { actOnMaster } from "./api";
import type { ExtraProps } from "./types";

// 商品の通常の仕入先を、これに切り替える
export function MakePrimary({ record, onSaved }: ExtraProps) {
  const { run, error, busy } = useAction();
  if (record.is_primary) return <p className="font-bold text-success">★ 通常の仕入先です</p>;
  if (!record.active) return null;
  return (
    <div className="flex flex-col items-start gap-2">
      <ErrorNotice error={error} onReload={onSaved} />
      <Button variant="outline" disabled={busy} onClick={() => void run(() => actOnMaster("supplier_items", record, "make_primary")).then((done) => done && onSaved())}>通常の仕入先にする</Button>
    </div>
  );
}
