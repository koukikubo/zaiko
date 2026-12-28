import { expect, test } from "vitest";
import { formatQuantity, minus, multiply, sum } from "../quantity";

test("余分な 0 を付けずに見せる", () => {
  expect(["2.0", "0.25", "10", null].map(formatQuantity)).toEqual(["2", "0.25", "10", "—"]);
});

test("小数の足し算・引き算・掛け算で、端数のずれを出さない", () => {
  expect([sum(["0.1", "0.2"]), minus("0.3", "0.1"), multiply("1.8", 3)]).toEqual(["0.3", "0.2", "5.4"]);
});
