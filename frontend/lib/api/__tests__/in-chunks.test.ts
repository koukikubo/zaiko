import { expect, test } from "vitest";
import { inChunks } from "../in-chunks";

test("500行ずつ順に送り、前の返事を次に渡す", async () => {
  const sizes: number[] = [];
  const lines = Array.from({ length: 1001 }, (_, index) => index);
  const last = await inChunks(lines, 0, async (version, part) => (sizes.push(part.length), version + 1));
  expect([sizes, last]).toEqual([[500, 500, 1], 3]);
});

test("行がなくても1回は送る", async () => {
  await expect(inChunks([], 0, async (version) => version + 1)).resolves.toBe(1);
});
