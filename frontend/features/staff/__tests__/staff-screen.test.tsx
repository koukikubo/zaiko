import { screen } from "@testing-library/react";
import { expect, test, vi } from "vitest";
import { renderInSession, staff, stubApi } from "@/test/session";
import { StaffScreen } from "../staff-screen";

const router = { replace: vi.fn() };
vi.mock("next/navigation", () => ({ useRouter: () => router }));

test("一覧に役割を日本語で出す", async () => {
  stubApi({ "GET /staffs?page=1": { staffs: [{ id: 2, name: "山本", name_kana: "やまもと", role: "staff", active: true, lock_version: 0 }] } });
  renderInSession(<StaffScreen />);
  expect(await screen.findByRole("cell", { name: "一般スタッフ" })).toBeInTheDocument();
});

test("管理者でなければ、一覧を読みに行かない", async () => {
  const calls = stubApi({}, staff);
  renderInSession(<StaffScreen />);
  expect(await screen.findByRole("alert")).toHaveTextContent("管理者だけ");
  expect(calls.map((it) => it.key)).toEqual(["GET /session"]);
});
