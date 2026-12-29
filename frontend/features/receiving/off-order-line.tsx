import { Button } from "@/components/ui/button";
import { QuantityInput } from "@/components/ui/quantity-input";
import type { OffOrderLine, Product } from "./off-order-api";

const control = "h-12 w-full rounded-lg border border-muted bg-white px-3 text-base sm:w-56";
type Props = { label: string; line: OffOrderLine; products: Product[]; onChange: (line: OffOrderLine) => void; onRemove?: () => void };

export function OffOrderLineInput({ label, line, products, onChange, onRemove }: Props) {
  const product = products.find((it) => String(it.supplierItemId) === line.supplierItemId);

  function choose(id: string) {
    const places = products.find((it) => String(it.supplierItemId) === id)?.places ?? [];
    onChange({ ...line, supplierItemId: id, placementId: places.length === 1 ? String(places[0]!.id) : "" });
  }
  return (
    <li className="flex flex-wrap items-center gap-3 rounded-lg border border-line bg-white p-4">
      <select required aria-label={`${label}の商品`} value={line.supplierItemId} onChange={(event) => choose(event.target.value)} className={control}>
        <option value="" disabled>商品を選ぶ</option>
        {products.map((it) => <option key={it.supplierItemId} value={it.supplierItemId} disabled={it.places.length === 0}>{it.name}{it.places.length === 0 && "（置き場所がありません）"}</option>)}
      </select>
      <select required aria-label={`${label}を入れる場所`} value={line.placementId} onChange={(event) => onChange({ ...line, placementId: event.target.value })} className={control}>
        <option value="" disabled>場所を選ぶ</option>
        {product?.places.map((it) => <option key={it.id} value={it.id}>{it.name}</option>)}
      </select>
      <QuantityInput required label={`${label}の届いた数`} unit={product?.unit ?? ""} value={line.quantity} onChange={(quantity) => onChange({ ...line, quantity })} />
      {onRemove && <Button variant="outline" className="px-4" aria-label={`${label}を消す`} onClick={onRemove}>消す</Button>}
    </li>
  );
}
