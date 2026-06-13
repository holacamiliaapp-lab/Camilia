// Cliente Supabase para el navegador (panel de administración B2B).
// Usa la clave anónima: el acceso a datos está protegido por RLS
// y las operaciones sensibles pasan por la edge function org-metrics.
import { createClient } from "@supabase/supabase-js";

export const supabase = createClient(
  process.env.NEXT_PUBLIC_SUPABASE_URL,
  process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY
);

// Llama a la edge function org-metrics con la sesión del admin.
export async function callOrgFunction(body) {
  const { data: sessionData } = await supabase.auth.getSession();
  const token = sessionData?.session?.access_token;
  if (!token) throw new Error("Sesión expirada");

  const response = await fetch(
    `${process.env.NEXT_PUBLIC_SUPABASE_URL}/functions/v1/org-metrics`,
    {
      method: "POST",
      headers: {
        Authorization: `Bearer ${token}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify(body),
    }
  );

  const json = await response.json();
  if (!response.ok) throw new Error(json.error || "Error del servidor");
  return json;
}
