import { ErrorNotice } from "./error-notice";

export function Loading({ error }: { error: Error | null }) {
  return error ? <ErrorNotice error={error} /> : <p role="status">読み込み中…</p>;
}
