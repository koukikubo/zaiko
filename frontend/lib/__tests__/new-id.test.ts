import { afterEach, expect, test, vi } from "vitest";
import { newId } from "../new-id";

afterEach(() => vi.unstubAllGlobals());

test("暗号化されていない接続（randomUUID がない）でも、毎回違う UUID を作る", () => {
  vi.stubGlobal("crypto", { getRandomValues: crypto.getRandomValues.bind(crypto) });
  const ids = [newId(), newId()];
  for (const id of ids) expect(id).toMatch(/^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/);
  expect(ids[0]).not.toBe(ids[1]);
});
