import { render, screen } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { useState } from "react";
import { expect, test } from "vitest";
import { QuantityInput } from "../quantity-input";

function Sample({ initial = "", base }: { initial?: string; base?: string }) {
  const [value, setValue] = useState(initial);
  return <QuantityInput label="鯛の残り" unit="kg" value={value} onChange={setValue} base={base} />;
}

test("空のときの −／＋ は、帳簿の数から数え始める", async () => {
  render(<Sample base="2.5" />);
  await userEvent.click(screen.getByRole("button", { name: "鯛の残りを1減らす" }));
  expect(screen.getByLabelText("鯛の残り")).toHaveValue("1.5");
});

test("0 より小さくしない", async () => {
  render(<Sample initial="0.5" />);
  await userEvent.click(screen.getByRole("button", { name: "鯛の残りを1減らす" }));
  expect(screen.getByLabelText("鯛の残り")).toHaveValue("0");
});

test("全角の数字も、半角にして受け取る", async () => {
  render(<Sample />);
  await userEvent.type(screen.getByLabelText("鯛の残り"), "１．５");
  expect(screen.getByLabelText("鯛の残り")).toHaveValue("1.5");
});

test("桁区切りのある数は、別の数に化けるので受け取らない", async () => {
  render(<Sample initial="3" />);
  const input = screen.getByLabelText("鯛の残り");
  await userEvent.click(input);
  await userEvent.paste("1,000");
  expect(input).toHaveValue("3");
});
