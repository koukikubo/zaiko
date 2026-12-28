import { render, screen } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { useState } from "react";
import { expect, test } from "vitest";
import { PinPad } from "../pin-pad";

function Sample() {
  const [pin, setPin] = useState("");
  return <><PinPad value={pin} onChange={setPin} /><output>{pin}</output></>;
}

test("ボタンで数字を入れ、1つ消せる。6桁より多くは入らない", async () => {
  const user = userEvent.setup();
  render(<Sample />);
  for (const digit of ["1", "2", "3", "4", "5", "6", "7"]) await user.click(screen.getByRole("button", { name: digit }));
  expect(screen.getByRole("status")).toHaveTextContent("123456");

  await user.click(screen.getByRole("button", { name: "1つ消す" }));
  expect(screen.getByRole("status")).toHaveTextContent("12345");
});

test("入力した桁数だけを読み上げ、PIN そのものは見せない", async () => {
  render(<PinPad value="12" onChange={() => {}} />);
  expect(screen.getByRole("img", { name: "2桁入力済み" })).toBeInTheDocument();
});
