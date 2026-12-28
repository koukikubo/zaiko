import { render, screen } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { beforeEach, expect, it, vi } from "vitest";
import { LoginForm } from "../login-form";

const replace = vi.fn();
vi.mock("next/navigation", () => ({ useRouter: () => ({ replace }) }));
const fetchMock = vi.fn<typeof fetch>();
const staffs = [{ id: 1, name: "松本" }, { id: 2, name: "山本" }];

beforeEach(() => {
  replace.mockReset();
  vi.stubGlobal("fetch", fetchMock.mockReset());
  window.localStorage.setItem("zaiko:last-staff-id", "2");
});

it("前回の人が選ばれていて、ログインするとホームへ移る", async () => {
  fetchMock.mockResolvedValue(Response.json({ csrf_token: "t" }, { status: 201 }));
  render(<LoginForm staffs={staffs} />);
  expect(screen.getByLabelText(/担当者/)).toHaveValue("2");
  await userEvent.type(screen.getByLabelText(/パスワード/), "test-pass");
  await userEvent.click(screen.getByRole("button", { name: "ログイン" }));
  expect(JSON.parse(String(fetchMock.mock.calls[0][1]?.body))).toEqual({ staff_id: 2, password: "test-pass" });
  expect(replace).toHaveBeenCalledWith("/");
});

it("失敗したら理由を出し、もう一度押せる", async () => {
  fetchMock.mockResolvedValue(Response.json({ error: { code: "invalid_credentials", message: "名前またはパスワードが違います。" } }, { status: 401 }));
  render(<LoginForm staffs={staffs} />);
  await userEvent.type(screen.getByLabelText(/パスワード/), "wrong");
  await userEvent.click(screen.getByRole("button", { name: "ログイン" }));
  expect(await screen.findByRole("alert")).toHaveTextContent("名前またはパスワードが違います。");
  expect(screen.getByRole("button", { name: "ログイン" })).toBeEnabled();
  expect(replace).not.toHaveBeenCalled();
});
