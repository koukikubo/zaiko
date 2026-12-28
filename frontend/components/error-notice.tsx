import { Button } from "@/components/ui/button";
import { ApiError } from "@/lib/api/client";
import { describeDetails } from "@/lib/api/error-details";

// 失敗の理由。ほかの人の変更とぶつかった（409）ときは、読み込み直しを案内する
export function ErrorNotice({ error, onReload }: { error: Error | null; onReload?: () => void }) {
  if (!error) return null;
  const lines = error instanceof ApiError ? describeDetails(error.details) : [];
  const conflicted = error instanceof ApiError && error.status === 409;

  return (
    <div role="alert" className="flex flex-col items-start gap-2 rounded-lg border border-danger bg-white px-4 py-3 text-danger">
      <p className="font-bold">{error.message}</p>
      {lines.length > 0 && <ul className="list-disc pl-5 text-[15px]">{lines.map((it) => <li key={it}>{it}</li>)}</ul>}
      {conflicted && onReload && <Button variant="outline" onClick={onReload}>読み込み直す</Button>}
    </div>
  );
}
