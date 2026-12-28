import { expect, test } from "vitest";
import { stubApi } from "@/test/session";
import { fetchAll } from "../fetch-all";

test("続きがなくなるまで読む", async () => {
  const calls = stubApi({ "GET /items?q=a&page=1": { items: [1, 2], next_page: 2 }, "GET /items?q=a&page=2": { items: [3], next_page: null } });
  await expect(fetchAll("items", { q: "a", item_id: "" })).resolves.toEqual([1, 2, 3]);
  expect(calls).toHaveLength(2);
});
