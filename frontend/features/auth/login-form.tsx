"use client";

import { useRouter } from "next/navigation";
import { InputField, SelectField } from "@/components/ui/field";
import { login, type LoginStaff } from "./api";
import { AuthForm } from "./auth-form";

const LAST_STAFF_KEY = "zaiko:last-staff-id";

export function LoginForm({ staffs }: { staffs: LoginStaff[] }) {
  const router = useRouter();
  const lastId = window.localStorage.getItem(LAST_STAFF_KEY);
  const initial = staffs.some((it) => String(it.id) === lastId) ? lastId! : "";

  async function submit(data: FormData) {
    const staffId = String(data.get("staff_id"));
    await login(Number(staffId), String(data.get("password")));
    window.localStorage.setItem(LAST_STAFF_KEY, staffId);
    router.replace("/");
  }

  return (
    <AuthForm
      title="ログイン"
      description="この端末を開く人を選び、パスワードを入力してください。"
      submitLabel="ログイン"
      note="ログインは1日の始めに1回です。そのあと入力する人を替えるときは、画面上部の「担当を切り替え」（PIN）を使います。"
      onSubmit={submit}
    >
      <SelectField id="staff_id" name="staff_id" label="担当者" hint={initial && "前回ログインした人が最初に選ばれています"} defaultValue={initial}>
        <option value="" disabled>選んでください</option>
        {staffs.map((it) => <option key={it.id} value={it.id}>{it.name}</option>)}
      </SelectField>
      <InputField id="password" name="password" type="password" autoComplete="off" label="パスワード" hint="5回続けて間違えると、15分間ログインできなくなります" />
    </AuthForm>
  );
}
