import { SessionProvider } from "@/features/session/session-provider";
import { AppShell } from "@/features/shell/app-shell";

export default function AppLayout({ children }: LayoutProps<"/">) {
  return (
    <SessionProvider>
      <AppShell>{children}</AppShell>
    </SessionProvider>
  );
}
