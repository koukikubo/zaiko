import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  output: "standalone",
  // 使っている部品の名前を応答に出さない
  poweredByHeader: false,
};

export default nextConfig;
