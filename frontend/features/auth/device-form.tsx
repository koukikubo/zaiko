"use client";

import { InputField } from "@/components/ui/field";
import { registerDevice } from "./api";
import { AuthForm } from "./auth-form";

export function DeviceForm({ onRegistered }: { onRegistered: () => Promise<void> }) {
  async function submit(data: FormData) {
    const value = (name: string) => String(data.get(name));
    await registerDevice({ store_code: value("store_code"), staff_name: value("staff_name"), password: value("password"), device_name: value("device_name") });
    await onRegistered();
  }

  return (
    <AuthForm
      title="この端末を登録"
      description="初めて使う端末です。管理者が登録すると、ログインできるようになります。"
      submitLabel="端末を登録"
      note="登録は端末ごとに1回です。お店の端末だけを登録してください。"
      onSubmit={submit}
    >
      <InputField id="store_code" name="store_code" label="店舗コード" autoCapitalize="none" autoComplete="off" />
      <InputField id="staff_name" name="staff_name" label="管理者の名前" autoComplete="off" />
      <InputField id="password" name="password" type="password" label="管理者のパスワード" autoComplete="off" />
      <InputField id="device_name" name="device_name" label="端末の名前" hint="例：厨房のタブレット" autoComplete="off" />
    </AuthForm>
  );
}
