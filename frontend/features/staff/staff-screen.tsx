"use client";

import { PageTitle } from "@/components/page-title";
import { MasterScreen } from "@/features/masters/master-screen";
import type { Master } from "@/features/masters/types";
import { useSession } from "@/features/session/session-provider";
import { StaffActions } from "./staff-actions";

const staffMaster: Master = {
  path: "staffs", title: "スタッフ", noun: "スタッフ", nameFields: ["name"], Extra: StaffActions,
  description: "ログインと入力担当に使う人です。PINは、本人がログインして「自分のPIN」で決めます。",
  fields: [
    { name: "name", label: "名前", type: "text", maxLength: 50 }, { name: "name_kana", label: "よみがな", type: "text", maxLength: 100 },
    { name: "role", label: "役割", type: "text", labels: { manager: "管理者", staff: "一般スタッフ" } },
    { name: "password", label: "最初のパスワード", type: "password", hint: "8文字以上" },
  ],
};

// スタッフ・権限（S-14）。一覧も管理者だけが見られる
export function StaffScreen() {
  const { session } = useSession();
  return (
    <>
      <PageTitle group="設定" title="スタッフ・権限" />
      {session.operator?.role === "manager" ? <MasterScreen master={staffMaster} /> : <p role="alert">この画面を使えるのは管理者だけです。管理者を入力担当にしてください。</p>}
    </>
  );
}
