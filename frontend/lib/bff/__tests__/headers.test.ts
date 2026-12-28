// @vitest-environment node
import { expect, it } from "vitest";
import { requestHeaders, responseHeaders } from "../headers";

it("要るものだけを渡し、送信元を名乗るヘッダーは捨てる", () => {
  const headers = requestHeaders(
    new Headers({
      Origin: "http://localhost:3001",
      "X-CSRF-Token": "t",
      "X-Forwarded-For": "1.2.3.4",
      "X-Forwarded-Host": "evil.example",
      Forwarded: "for=1.2.3.4",
      "X-Real-IP": "1.2.3.4",
      Authorization: "secret",
    }),
  );
  expect(Object.fromEntries(headers)).toEqual({ origin: "http://localhost:3001", "x-csrf-token": "t" });
});

it("ZAIKO の Cookie だけを渡す", () => {
  const headers = requestHeaders(new Headers({ Cookie: "other=1; __Host-zaiko_session=a=b; __Host-zaiko_device=d" }));
  expect(headers.get("cookie")).toBe("__Host-zaiko_session=a=b; __Host-zaiko_device=d");
});

it("応答も許可したものだけを返し、Cookie は1つずつ残す", () => {
  const source = new Headers({ Server: "puma", "X-Runtime": "0.1", "Content-Type": "application/pdf", "Content-Disposition": "inline" });
  source.append("Set-Cookie", "a=1; HttpOnly");
  source.append("Set-Cookie", "b=2; HttpOnly");
  const headers = responseHeaders(source);
  expect(headers.getSetCookie()).toEqual(["a=1; HttpOnly", "b=2; HttpOnly"]);
  headers.delete("set-cookie");
  expect(Object.fromEntries(headers)).toEqual({ "cache-control": "no-store", "content-disposition": "inline", "content-type": "application/pdf" });
});
