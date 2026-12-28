"use client";

import { type FormEvent, useCallback, useEffect, useState } from "react";
import { ErrorNotice } from "@/components/error-notice";
import { Button } from "@/components/ui/button";
import { fetchLoginStaffs, type LoginStaff } from "@/features/auth/api";
import { useSession } from "@/features/session/session-provider";
import { useAction } from "@/features/session/use-action";
import { selectOperator } from "./api";
import { PIN_MIN, PinPad } from "./pin-pad";

// 入力担当の切り替え（カンプ Switch）。ポジションは API にないので、分けずに並べる
export function SwitchDialog() {
  const { setOperator, closeSwitch } = useSession();
  const { run, error, busy } = useAction();
  const [staffs, setStaffs] = useState<LoginStaff[]>([]);
  const [staff, setStaff] = useState<LoginStaff | null>(null);
  const [pin, setPin] = useState("");
  const open = useCallback((dialog: HTMLDialogElement | null) => void (dialog && !dialog.open && dialog.showModal()), []);

  // 一覧の読み込みは開いたときの1回だけ
  useEffect(() => void run(async () => setStaffs(await fetchLoginStaffs())), []); // eslint-disable-line react-hooks/exhaustive-deps

  async function submit(event: FormEvent) {
    event.preventDefault();
    if (!staff) return;
    const done = await run(async () => setOperator(await selectOperator(staff.id, pin)));
    if (done) closeSwitch();
    else setPin("");
  }

  return (
    <dialog ref={open} aria-labelledby="switch-title" onClose={closeSwitch} className="m-auto w-full max-w-[1040px] rounded-lg bg-paper text-ink backdrop:bg-ink/55">
      <form onSubmit={submit} className="flex flex-wrap">
        <section className="flex flex-[1_1_480px] flex-col gap-2.5 p-5 sm:px-8 sm:py-7">
          <h1 id="switch-title" className="text-2xl font-bold">入力担当を切り替える</h1>
          <p className="text-[15px] text-sub">これから入力する人を選び、PINを入力してください。</p>
          <div role="radiogroup" aria-label="入力する人" className="grid grid-cols-2 gap-2 sm:grid-cols-4">
            {staffs.map((it) => (
              <label key={it.id} className="flex min-h-13 cursor-pointer items-center justify-center rounded-lg border border-line bg-white px-2 text-[15px] font-bold has-checked:border-2 has-checked:border-primary has-checked:bg-selected has-focus-visible:outline-4">
                <input type="radio" name="operator" className="sr-only" checked={staff?.id === it.id} onChange={() => { setStaff(it); setPin(""); }} />
                {it.name}
              </label>
            ))}
          </div>
          <p className="mt-1.5 text-sm text-sub">10分間操作がないと、入力担当は自動で「未選択」に戻ります。</p>
        </section>
        <section className="flex flex-[1_1_300px] flex-col items-center gap-3.5 border-line bg-white p-5 sm:border-l sm:px-8 sm:py-7">
          <p className="font-bold">{staff ? `${staff.name}さんのPIN（4〜6桁）` : "左から入力する人を選んでください"}</p>
          <ErrorNotice error={error} />
          <PinPad value={pin} onChange={setPin} />
          <Button type="submit" disabled={!staff || pin.length < PIN_MIN || busy} className="w-full max-w-[252px]">
            {staff ? `${staff.name}さんに切り替える` : "切り替える"}
          </Button>
          <button type="button" className="min-h-12 cursor-pointer px-2 font-bold text-primary underline" onClick={closeSwitch}>キャンセル</button>
        </section>
      </form>
    </dialog>
  );
}
