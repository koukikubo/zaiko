import { screen, waitFor } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { expect, test, vi } from "vitest";
import { useSession } from "@/features/session/session-provider";
import { apiError, renderInSession, staff, stubApi } from "@/test/session";
import { SwitchDialog } from "../switch-dialog";

const router = { replace: vi.fn() };
vi.mock("next/navigation", () => ({ useRouter: () => router }));
const staffs = { "GET /login_staffs": { staffs: [{ id: 1, name: "松本" }, { id: 2, name: "山本" }] } };

function Sample() {
  const { session, switching, openSwitch } = useSession();
  return <><p>今: {session.operator?.name}</p><button onClick={openSwitch}>開く</button>{switching && <SwitchDialog />}</>;
}

async function enter(user: ReturnType<typeof userEvent.setup>) {
  renderInSession(<Sample />);
  await user.click(await screen.findByRole("button", { name: "開く" }));
  await user.click(await screen.findByRole("radio", { name: "山本" }));
  for (const digit of "1234") await user.click(screen.getByRole("button", { name: digit }));
  await user.click(screen.getByRole("button", { name: "山本さんに切り替える" }));
}

test("人を選んで PIN を入れると、入力担当が変わって閉じる", async () => {
  const calls = stubApi({ ...staffs, "PATCH /operator": { operator: staff } });
  await enter(userEvent.setup());
  expect(await screen.findByText("今: 山本")).toBeInTheDocument();
  expect(screen.queryByRole("dialog")).not.toBeInTheDocument();
  expect(calls.at(-1)).toEqual({ key: "PATCH /operator", body: { staff_id: 2, pin: "1234" } });
});

test("PIN が違えば理由を出し、入れ直せるように空にする", async () => {
  stubApi({ ...staffs, "PATCH /operator": apiError(422, "invalid_pin", "PIN が違います。") });
  await enter(userEvent.setup());
  expect(await screen.findByRole("alert")).toHaveTextContent("PIN が違います。");
  await waitFor(() => expect(screen.getByRole("img", { name: "0桁入力済み" })).toBeInTheDocument());
  expect(screen.getByText("今: 松本")).toBeInTheDocument();
});
