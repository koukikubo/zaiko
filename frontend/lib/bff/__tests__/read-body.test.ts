// @vitest-environment node
import { expect, it } from "vitest";
import { MAX_BODY_BYTES, readBody } from "../read-body";

const post = (body: BodyInit | null) => new Request("http://localhost/", { method: "POST", body, duplex: "half" } as RequestInit);
const stream = (...sizes: number[]) =>
  new ReadableStream({
    start(controller) {
      for (const size of sizes) controller.enqueue(new Uint8Array(size).fill(size % 256));
      controller.close();
    },
  });

it("分かれて届いた本文を、順番どおりにつなぐ", async () => {
  expect(await readBody(post(stream(1, 2)))).toEqual(new Uint8Array([1, 2, 2]));
});

it("本文がなければ空を返す", async () => {
  expect(await readBody(post(null))).toHaveLength(0);
});

it("上限ちょうどは通す", async () => {
  expect(await readBody(post(stream(MAX_BODY_BYTES)))).toHaveLength(MAX_BODY_BYTES);
});

it("上限を超えたら、大きさの申告がなくても止める", async () => {
  expect(await readBody(post(stream(MAX_BODY_BYTES, 1)))).toBeNull();
});
