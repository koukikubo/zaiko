import { screen, waitFor } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { expect, test, vi } from "vitest";
import { renderInSession, stubApi } from "@/test/session";
import { StoreScreen } from "../store-screen";

const router = { replace: vi.fn() };
vi.mock("next/navigation", () => ({ useRouter: () => router }));

test("定休日と営業日の区切りを、版と一緒に保存する", async () => {
  const store = { name: "浅井", business_day_start: "04:00", closed_wdays: [0], decimal_enabled: true, decimal_places: 2, lock_version: 3 };
  const calls = stubApi({ "GET /store": { store }, "PATCH /store": { store: { ...store, lock_version: 4 } } });
  renderInSession(<StoreScreen />);
  await userEvent.click(await screen.findByRole("checkbox", { name: "水" }));
  await userEvent.click(screen.getByRole("button", { name: "保存" }));
  await waitFor(() => expect(calls.find((it) => it.key === "PATCH /store")?.body).toEqual({ ...store, closed_wdays: [0, 3] }));
  expect(await screen.findByText("保存しました。")).toBeInTheDocument();
});
