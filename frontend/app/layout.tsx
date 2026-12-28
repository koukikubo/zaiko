import type { Metadata } from "next";
import { connection } from "next/server";
import type { ReactNode } from "react";
import "@fontsource-variable/noto-sans-jp";
import "./globals.css";

export const metadata: Metadata = { title: "ZAIKO", description: "おおさか料理浅井 在庫管理" };

export default async function RootLayout({ children }: Readonly<{ children: ReactNode }>) {
  // CSP の nonce は毎回変わるので、画面を作り置きしない
  await connection();
  return (
    <html lang="ja">
      <body className="flex min-h-dvh flex-col">{children}</body>
    </html>
  );
}
