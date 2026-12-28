import { notFound } from "next/navigation";
import { isMasterName } from "@/features/masters/definitions";
import { MasterPage } from "@/features/masters/master-page";

export default async function Page({ params }: PageProps<"/masters/[name]">) {
  const { name } = await params;
  if (name !== "codes" && !isMasterName(name)) notFound();
  return <MasterPage name={name} />;
}
