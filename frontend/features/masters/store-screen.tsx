"use client";

import { type FormEvent, useState } from "react";
import { ErrorNotice } from "@/components/error-notice";
import { Loading } from "@/components/loading";
import { Button } from "@/components/ui/button";
import { InputField, SelectField } from "@/components/ui/field";
import { useSession } from "@/features/session/session-provider";
import { useAction } from "@/features/session/use-action";
import { useLoad } from "@/features/session/use-load";
import { api } from "@/lib/api/client";

type Store = { name: string; business_day_start: string; closed_wdays: number[]; decimal_enabled: boolean; decimal_places: number; lock_version: number };
const WEEKDAYS = ["日", "月", "火", "水", "木", "金", "土"];

// 店舗の設定（S-13f、システム共通設定）
export function StoreScreen() {
  const { session } = useSession();
  const { data: store, error, reload } = useLoad("store", async () => (await api<{ store: Store }>("/store")).store);
  const action = useAction();
  const [saved, setSaved] = useState(false);
  if (!store) return <Loading error={error} />;

  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const data = new FormData(event.currentTarget);
    const body = {
      name: String(data.get("name")), business_day_start: String(data.get("business_day_start")), closed_wdays: data.getAll("closed_wdays").map(Number),
      decimal_enabled: data.has("decimal_enabled"), decimal_places: Number(data.get("decimal_places")), lock_version: store!.lock_version,
    };
    setSaved(false);
    if (!(await action.run(() => api("/store", { method: "PATCH", body })))) return;
    setSaved(true);
    reload();
  }

  return (
    <form key={store.lock_version} method="post" onSubmit={submit} className="flex max-w-[640px] flex-col gap-6">
      <ErrorNotice error={action.error} onReload={reload} />
      {saved && <p role="status" className="text-success">保存しました。</p>}
      <InputField id="name" name="name" label="店舗名" maxLength={150} defaultValue={store.name} />
      <InputField id="business_day_start" name="business_day_start" type="time" label="営業日の区切り" hint="この時刻より前の作業は、前の日の分として記録します" defaultValue={store.business_day_start} />
      <fieldset>
        <legend className="font-bold">定休日</legend>
        <p className="text-sm text-muted">発注した物が届く日の計算に使います</p>
        <div className="flex flex-wrap gap-x-5">
          {WEEKDAYS.map((day, index) => <label key={day} className="flex min-h-11 items-center gap-2"><input type="checkbox" name="closed_wdays" value={index} defaultChecked={store.closed_wdays.includes(index)} className="size-5" />{day}</label>)}
        </div>
      </fieldset>
      <label className="flex min-h-11 items-center gap-3 font-bold"><input type="checkbox" name="decimal_enabled" defaultChecked={store.decimal_enabled} className="size-5" />数量に小数を使う</label>
      <SelectField id="decimal_places" name="decimal_places" label="小数の桁" hint="単位ごとに決めていないときの桁数" defaultValue={store.decimal_places}>
        {[0, 1, 2, 3].map((it) => <option key={it} value={it}>{it === 0 ? "整数だけ" : `小数第${it}位まで`}</option>)}
      </SelectField>
      {session.operator?.role === "manager" ? <Button type="submit" disabled={action.busy} className="self-start">保存</Button> : <p className="text-sm text-sub">変更できるのは管理者だけです。</p>}
    </form>
  );
}
