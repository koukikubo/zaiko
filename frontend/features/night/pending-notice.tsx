import { ButtonLink } from "@/components/ui/button-link";
import { type Pending, supplierNames } from "@/features/daily/api";

// 仕分けが残っている間は数えさせない。届いた物が帳簿にないまま数えると、二重に計上されるため
export function PendingNotice({ pending }: { pending: Pending[] }) {
  return (
    <section role="alert" className="flex flex-col items-start gap-3 rounded-lg border-2 border-danger bg-white p-5">
      <h2 className="text-xl font-bold text-danger">先に朝の仕分けを終えてください</h2>
      <p>{supplierNames(pending)}の納品が残っています。仕分完了を押すと、在庫チェックを始められます。</p>
      <ButtonLink href="/receiving">仕分けをする</ButtonLink>
    </section>
  );
}
