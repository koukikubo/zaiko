import { expect, test } from "vitest";
import { allocate } from "../allocate";

const slots = [
  { id: 1, planned: "2", order: 1, main: false },
  { id: 2, planned: "1", order: 2, main: false },
  { id: 3, planned: "3", order: 3, main: true },
];
const planned = (total: string, given = slots) => allocate(given, total).map((it) => it.planned);

test("増えた分は本在庫へ入れる", () => expect(planned("8")).toEqual(["2", "1", "5"]));
test("減った分は本在庫から、次に入れる順の後ろから引く", () => {
  expect(planned("4")).toEqual(["2", "1", "1"]);
  expect(planned("2")).toEqual(["2", "0", "0"]);
});
test("本在庫がなければ、増えた分は入れる順が最初の場所へ", () => expect(planned("5", slots.slice(0, 2))).toEqual(["4", "1"]));
test("小数でも合計がずれない", () => {
  expect(planned("0.3", [{ id: 1, planned: "0.1", order: 1, main: false }, { id: 2, planned: "0", order: 2, main: true }])).toEqual(["0.1", "0.2"]);
});
test("本在庫が2か所でも、入れる順の後ろから引く", () => {
  expect(planned("7", [{ id: 1, planned: "5", order: 1, main: true }, { id: 2, planned: "5", order: 2, main: true }])).toEqual(["5", "2"]);
});
