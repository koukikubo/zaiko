import { CountScreen } from "@/features/night/count-screen";

export default async function Page({ params }: PageProps<"/night/[locationId]">) {
  return <CountScreen locationId={Number((await params).locationId)} />;
}
