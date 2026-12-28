import { minus, sum } from "@/lib/quantity";

export type Slot = { id: number; planned: string; order: number; main: boolean };

// 届く数が変わったときの振り分け。サーバーの案（CalculateItem・DistributeShortage）と同じ順で足し引きする
//   増えた分: 本在庫へ（なければ、入れる順が最初の場所へ）
//   減った分: 本在庫から、次にほかの場所から。どちらも入れる順の後ろから
export function allocate(slots: Slot[], total: string): Slot[] {
  const byOrder = [...slots].sort((a, b) => a.order - b.order);
  const planned = new Map(slots.map((it) => [it.id, it.planned]));
  let change = minus(total, sum(slots.map((it) => it.planned)));

  if (Number(change) > 0) {
    const target = byOrder.find((it) => it.main) ?? byOrder[0];
    if (target) planned.set(target.id, sum([target.planned, change]));
  }
  const fromLast = byOrder.reverse();
  for (const slot of [...fromLast.filter((it) => it.main), ...fromLast.filter((it) => !it.main)]) {
    if (Number(change) >= 0) break;
    const reduced = Math.min(Number(slot.planned), -Number(change));
    planned.set(slot.id, minus(slot.planned, reduced));
    change = sum([change, reduced]);
  }
  return slots.map((it) => ({ ...it, planned: planned.get(it.id)! }));
}
