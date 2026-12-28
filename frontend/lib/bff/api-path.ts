// 転送してよいパスの形（security-threat-model.md P1）。
// 英数字・_・- だけの区切りで、最後だけ .pdf と .csv を許す。.. も // も % もここで落ちる
const API_PATH = /^\/api\/v1(?:\/[A-Za-z0-9_-]+)+(?:\.(?:pdf|csv))?$/;

export const isApiPath = (pathname: string) => API_PATH.test(pathname);
