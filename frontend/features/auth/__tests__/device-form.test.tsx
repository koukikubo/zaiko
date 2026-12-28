import { render, screen } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { expect, it, vi } from "vitest";
import { DeviceForm } from "../device-form";

it("入力した内容で端末を登録し、終わったら知らせる", async () => {
  const fetchMock = vi.fn<typeof fetch>().mockResolvedValue(Response.json({ device: { id: 1 } }, { status: 201 }));
  vi.stubGlobal("fetch", fetchMock);
  const onRegistered = vi.fn(async () => {});
  render(<DeviceForm onRegistered={onRegistered} />);
  await userEvent.type(screen.getByLabelText(/店舗コード/), "asai");
  await userEvent.type(screen.getByLabelText(/管理者の名前/), "松本");
  await userEvent.type(screen.getByLabelText(/管理者のパスワード/), "test-pass");
  await userEvent.type(screen.getByLabelText(/端末の名前/), "厨房");
  await userEvent.click(screen.getByRole("button", { name: "端末を登録" }));
  expect(JSON.parse(String(fetchMock.mock.calls[0][1]?.body))).toEqual({ store_code: "asai", staff_name: "松本", password: "test-pass", device_name: "厨房" });
  expect(onRegistered).toHaveBeenCalledOnce();
});
