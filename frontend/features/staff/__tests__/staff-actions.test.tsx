import { screen, waitFor } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { expect, test, vi } from "vitest";
import { manager, renderInSession, stubApi } from "@/test/session";
import { StaffActions } from "../staff-actions";

const router = { replace: vi.fn() };
vi.mock("next/navigation", () => ({ useRouter: () => router }));
const person = { id: 2, name: "山本", role: "staff", active: true, lock_version: 4 };

test("役割を変える・パスワードを決め直す・無効にする", async () => {
  const calls = stubApi({ "POST /staffs/2/change_role": {}, "POST /staffs/2/reset_password": {}, "POST /staffs/2/deactivate": {} });
  const saved = vi.fn();
  renderInSession(<StaffActions record={person} onSaved={saved} />);
  await userEvent.click(await screen.findByRole("button", { name: "管理者にする" }));
  await waitFor(() => expect(saved).toHaveBeenCalledTimes(1));
  await userEvent.type(screen.getByLabelText(/新しいパスワード/), "password-for-test");
  await userEvent.click(screen.getByRole("button", { name: "パスワードを決め直す" }));
  await waitFor(() => expect(saved).toHaveBeenCalledTimes(2));
  await userEvent.click(screen.getByRole("button", { name: "無効にする" }));
  await waitFor(() => expect(saved).toHaveBeenCalledTimes(3));
  expect(calls.slice(1)).toEqual([
    { key: "POST /staffs/2/change_role", body: { role: "manager", lock_version: 4 } },
    { key: "POST /staffs/2/reset_password", body: { password: "password-for-test", lock_version: 4 } },
    { key: "POST /staffs/2/deactivate", body: { lock_version: 4 } },
  ]);
});

test("自分自身の役割・有効・パスワードは変えさせない（サーバーが断るため）", async () => {
  stubApi({});
  renderInSession(<StaffActions record={{ ...person, id: manager.id }} onSaved={() => {}} />);
  expect(await screen.findByText(/自分自身の役割・パスワードは変えられません/)).toBeInTheDocument();
  expect(screen.queryByRole("button", { name: "無効にする" })).not.toBeInTheDocument();
  expect(screen.queryByLabelText(/新しいパスワード/)).not.toBeInTheDocument();
});
