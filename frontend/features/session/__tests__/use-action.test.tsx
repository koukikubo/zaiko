import { act, screen } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { expect, test, vi } from "vitest";
import { api } from "@/lib/api/client";
import { apiError, renderInSession, stubApi } from "@/test/session";
import { useSession } from "../session-provider";
import { useAction } from "../use-action";

const router = { replace: vi.fn() };
vi.mock("next/navigation", () => ({ useRouter: () => router }));

function Sample() {
  const { session, switching } = useSession();
  const { run, error } = useAction();
  return (
    <>
      <button onClick={() => void run(() => api("/x", { method: "POST" }))}>送る</button>
      <p>{session.operator ? "担当あり" : "未選択"}・{switching ? "切り替え中" : "閉じている"}・{error?.message}</p>
    </>
  );
}

const send = async (reply: Response) => {
  stubApi({ "POST /x": reply });
  renderInSession(<Sample />);
  await userEvent.click(await screen.findByRole("button", { name: "送る" }));
};

test("失敗の理由を画面に渡す", async () => {
  await send(apiError(403, "forbidden", "権限がありません。"));
  expect(await screen.findByText("担当あり・閉じている・権限がありません。")).toBeInTheDocument();
});

test("入力担当が切れていれば、未選択にして切り替えを開く", async () => {
  await send(apiError(403, "operator_required", "入力担当を選んでください。"));
  expect(await screen.findByText("未選択・切り替え中・入力担当を選んでください。")).toBeInTheDocument();
});

test("ログインが切れていれば、ログイン画面に移る", async () => {
  await send(apiError(401, "unauthenticated"));
  await vi.waitFor(() => expect(router.replace).toHaveBeenCalledWith("/login"));
});

test("続けて2回押されても、1回しか送らない", async () => {
  const calls = stubApi({ "POST /x": {} });
  renderInSession(<Sample />);
  const button = await screen.findByRole("button", { name: "送る" });
  act(() => { button.click(); button.click(); });
  await screen.findByText("担当あり・閉じている・");
  expect(calls.filter((it) => it.key === "POST /x")).toHaveLength(1);
});
