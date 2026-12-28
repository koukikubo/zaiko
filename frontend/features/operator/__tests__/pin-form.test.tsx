import { screen } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { expect, test, vi } from "vitest";
import { renderInSession, stubApi } from "@/test/session";
import { PinForm } from "../pin-form";

const router = { replace: vi.fn() };
vi.mock("next/navigation", () => ({ useRouter: () => router }));

async function fill(pin: string, again: string) {
  const user = userEvent.setup();
  renderInSession(<PinForm />);
  await user.type(await screen.findByLabelText(/パスワード/), "password-for-test");
  await user.type(screen.getByLabelText(/新しいPIN/), pin);
  await user.type(screen.getByLabelText(/もう一度/), again);
  await user.click(screen.getByRole("button", { name: "PINを決める" }));
}

test("パスワードと新しい PIN を送り、決まったことを伝える", async () => {
  const calls = stubApi({ "PUT /operator/pin": undefined });
  await fill("1234", "1234");
  expect(await screen.findByText("松本さんのPINを決めました。")).toBeInTheDocument();
  expect(calls.at(-1)).toEqual({ key: "PUT /operator/pin", body: { password: "password-for-test", pin: "1234" } });
});

test("2回の PIN が違えば、送らずに知らせる", async () => {
  const calls = stubApi({});
  await fill("1234", "1235");
  expect(await screen.findByRole("alert")).toHaveTextContent("2回のPINが違います");
  expect(calls.map((it) => it.key)).toEqual(["GET /session"]);
});
