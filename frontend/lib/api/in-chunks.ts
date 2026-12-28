const MAX_LINES = 500; // サーバーが1回に受け取る明細の上限

// 明細を上限ずつ順に送る。送るたびに版が上がるので、前の返事を次に渡す
export async function inChunks<L, R>(lines: L[], start: R, send: (current: R, part: L[]) => Promise<R>): Promise<R> {
  let current = start;
  for (let from = 0; from === 0 || from < lines.length; from += MAX_LINES) current = await send(current, lines.slice(from, from + MAX_LINES));
  return current;
}
