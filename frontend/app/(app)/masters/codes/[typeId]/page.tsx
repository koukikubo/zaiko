import { CodeValuesScreen } from "@/features/masters/code-values-screen";

export default async function Page({ params }: PageProps<"/masters/codes/[typeId]">) {
  return <CodeValuesScreen typeId={Number((await params).typeId)} />;
}
