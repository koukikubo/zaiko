// @vitest-environment node
import { expect, it } from "vitest";
import { isApiPath } from "../api-path";

it.each(["/api/v1/items", "/api/v1/purchase_orders/1/sheet", "/api/v1/proof_list.csv", "/api/v1/sorting_sheet.pdf"])("%s は通す", (path) => {
  expect(isApiPath(path)).toBe(true);
});

it.each([
  "/up",
  "/api/v1",
  "/api/v2/items",
  "/api/v1/../admin",
  "/api/v1/%2e%2e/admin",
  "/api/v1//evil.example/",
  "/api/v1/http://169.254.169.254/",
  "/api/v1/items%2f..%2fadmin",
  "/api/v1/a%5cb",
  "/api/v1/items.rb",
  "/api/v1/items\n",
])("%s は通さない", (path) => {
  expect(isApiPath(path)).toBe(false);
});
