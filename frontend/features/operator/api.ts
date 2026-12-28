import type { Staff } from "@/features/auth/api";
import { api } from "@/lib/api/client";

export const selectOperator = async (staffId: number, pin: string) =>
  (await api<{ operator: Staff }>("/operator", { method: "PATCH", body: { staff_id: staffId, pin } })).operator;
export const setPin = (password: string, pin: string) => api<void>("/operator/pin", { method: "PUT", body: { password, pin } });
