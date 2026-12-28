"use client";

import { type KeyboardEvent, useState } from "react";
import { formatYen } from "@/lib/quantity";
import type { Candidate } from "./api";

const SHOWN = 8;

// 商品を足す。自由入力はさせず、マスタの候補から選ぶ
export function AddItem({ candidates, onAdd }: { candidates: Candidate[]; onAdd: (candidate: Candidate) => void }) {
  const [text, setText] = useState("");
  const [active, setActive] = useState(0); // ↑↓ で選んでいる候補
  const word = text.trim();
  const found = word === "" ? [] : candidates.filter((it) => it.kana.startsWith(word) || it.item.name.includes(word));
  const shown = found.slice(0, SHOWN);
  const search = (value: string) => { setText(value); setActive(0); };
  const add = (it: Candidate | undefined) => { if (it && it.slots.length > 0) { onAdd(it); search(""); } };

  function onKeyDown(event: KeyboardEvent<HTMLInputElement>) {
    if (event.nativeEvent.isComposing) return; // 日本語の変換中は、変換の操作に任せる
    const step = { ArrowDown: 1, ArrowUp: -1 }[event.key];
    if (step === undefined && event.key !== "Enter") return;
    event.preventDefault();
    if (step === undefined) add(shown[active]);
    else setActive((now) => Math.max(0, Math.min(shown.length - 1, now + step)));
  }

  return (
    <section className="flex flex-col gap-2 rounded-lg border border-line bg-white p-4">
      <label htmlFor="add-item" className="font-bold">商品を追加</label>
      <input id="add-item" autoComplete="off" value={text} placeholder="商品名・よみがな" onChange={(event) => search(event.target.value)} onKeyDown={onKeyDown}
        role="combobox" aria-expanded={shown.length > 0} aria-controls="add-item-list" aria-activedescendant={shown[active] && `add-item-${shown[active].supplierItemId}`} className="h-12 max-w-md rounded-lg border border-muted px-3.5" />
      <ul id="add-item-list" role="listbox" aria-label="商品の候補" className="flex flex-col gap-1">
        {shown.map((it, index) => (
          <li key={it.supplierItemId} id={`add-item-${it.supplierItemId}`} role="option" aria-selected={index === active}>
            <button type="button" disabled={it.slots.length === 0} onClick={() => add(it)}
              className={`${index === active ? "bg-selected" : ""} flex min-h-12 w-full max-w-md cursor-pointer flex-wrap items-center gap-x-3 rounded-lg px-3 text-left hover:bg-selected disabled:cursor-not-allowed disabled:opacity-60`}>
              <b>{it.item.name}</b>
              <span className="text-sm text-sub">{it.supplier.name} ・ {Number(it.masterPrice) > 0 ? `${formatYen(it.masterPrice)} / ${it.unit}` : "単価 未設定"}{it.slots.length === 0 && " ・ 置き場所がありません"}</span>
            </button>
          </li>
        ))}
      </ul>
      {word !== "" && found.length === 0 && <p className="text-sm text-sub">見つかりません。商品マスタにない商品は発注できません。</p>}
      {found.length > SHOWN && <p className="text-sm text-sub">ほか {found.length - SHOWN} 件。続けて入力すると絞れます。</p>}
    </section>
  );
}
