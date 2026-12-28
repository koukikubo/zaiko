import { api, setCsrfToken } from "@/lib/api/client";

export type Staff = { id: number; name: string; role: string };
export type Session = { store: { name: string }; staff: Staff; operator: Staff | null; csrf_token: string };
export type LoginStaff = { id: number; name: string };
export type DeviceRegistration = { store_code: string; staff_name: string; password: string; device_name: string };

const remember = (session: Session) => {
  setCsrfToken(session.csrf_token);
  return session;
};

export const fetchSession = async () => remember(await api<Session>("/session"));
export const login = async (staffId: number, password: string) =>
  remember(await api<Session>("/session", { method: "POST", body: { staff_id: staffId, password } }));
export const logout = async () => {
  await api("/session", { method: "DELETE" });
  setCsrfToken(null);
};
export const fetchLoginStaffs = async () => (await api<{ staffs: LoginStaff[] }>("/login_staffs")).staffs;
export const registerDevice = (body: DeviceRegistration) => api("/devices", { method: "POST", body });
