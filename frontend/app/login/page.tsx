import { AppHeader } from "@/components/app-header";
import { LoginScreen } from "@/features/auth/login-screen";

export default function Page() {
  return (
    <>
      <AppHeader storeName="おおさか料理浅井" />
      <main className="flex flex-1 items-start justify-center px-4 py-10 sm:px-6 sm:py-20">
        <LoginScreen />
      </main>
    </>
  );
}
