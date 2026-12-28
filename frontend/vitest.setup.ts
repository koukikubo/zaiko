import "@testing-library/jest-dom/vitest";
import { cleanup } from "@testing-library/react";
import { afterEach } from "vitest";

// jsdom の dialog は開けないので、開いた印だけを付ける
if (globalThis.window) {
  HTMLDialogElement.prototype.showModal ??= function () {
    this.open = true;
  };
}

afterEach(() => {
  cleanup();
  globalThis.window?.localStorage.clear();
});
