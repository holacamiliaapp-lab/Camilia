import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

export function createSupabaseClient(authHeader: string | null) {
  return createClient(
    Deno.env.get("SUPABASE_URL") ?? "",
    Deno.env.get("SUPABASE_ANON_KEY") ?? "",
    {
      global: {
        headers: authHeader ? { Authorization: authHeader } : {},
      },
    },
  );
}

export function createServiceClient() {
  return createClient(
    Deno.env.get("SUPABASE_URL") ?? "",
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "",
  );
}

export async function getUserId(
  supabase: ReturnType<typeof createSupabaseClient>,
): Promise<string> {
  const { data: { user }, error } = await supabase.auth.getUser();
  if (error || !user) throw new Error("No autenticado");
  return user.id;
}

export type ProfilePremiumFields = {
  is_premium?: boolean;
  premium_expires_at?: string | null;
};

export function isUserPremium(profile: ProfilePremiumFields | null | undefined): boolean {
  if (!profile?.is_premium) return false;
  if (!profile.premium_expires_at) return true;
  return new Date(profile.premium_expires_at) > new Date();
}

export async function checkUsageLimits(
  serviceClient: ReturnType<typeof createServiceClient>,
  userId: string,
  type: "message" | "sos",
): Promise<{ allowed: boolean; isPremium: boolean }> {
  await serviceClient.rpc("reset_daily_usage_if_needed", { p_user_id: userId });

  const { data: profile } = await serviceClient
    .from("profiles")
    .select("is_premium, premium_expires_at, daily_claude_messages, daily_sos_count")
    .eq("id", userId)
    .single();

  if (!profile) throw new Error("Perfil no encontrado");

  if (isUserPremium(profile)) {
    return { allowed: true, isPremium: true };
  }

  if (type === "message" && profile.daily_claude_messages >= 3) {
    return { allowed: false, isPremium: false };
  }
  if (type === "sos" && profile.daily_sos_count >= 3) {
    return { allowed: false, isPremium: false };
  }

  return { allowed: true, isPremium: false };
}

export async function incrementUsage(
  serviceClient: ReturnType<typeof createServiceClient>,
  userId: string,
  type: "message" | "sos",
) {
  const field = type === "message" ? "daily_claude_messages" : "daily_sos_count";
  const { data: profile } = await serviceClient
    .from("profiles")
    .select(field)
    .eq("id", userId)
    .single();

  if (profile) {
    await serviceClient
      .from("profiles")
      .update({ [field]: (profile[field] ?? 0) + 1 })
      .eq("id", userId);
  }
}

const WELLNESS_MODULES = [
  "sugar", "glucose", "anxiety", "sleep", "mental", "habits", "nutrition", "fitness",
];

export async function buildUserContext(
  serviceClient: ReturnType<typeof createServiceClient>,
  userId: string,
  sessionType = "coach",
  moduleOverride?: string,
): Promise<string> {
  const contextModule = moduleOverride ??
    (WELLNESS_MODULES.includes(sessionType) ? sessionType : "");
  const needsFoodContext = ["nutrition", "glucose", "sugar"].includes(contextModule);
  const [profileRes, sugarRes, healthRes, moduleProfilesRes, cravingsRes, relapsesRes, modulesRes, foodLogsRes] =
    await Promise.all([
      serviceClient.from("profiles").select("*").eq("id", userId).single(),
      serviceClient.from("sugar_profiles").select("*").eq("user_id", userId).single(),
      serviceClient.from("health_profiles").select("*").eq("user_id", userId).single(),
      serviceClient.from("module_profiles").select("*").eq("user_id", userId),
      serviceClient
        .from("craving_logs")
        .select("*")
        .eq("user_id", userId)
        .order("logged_at", { ascending: false })
        .limit(5),
      serviceClient
        .from("relapse_events")
        .select("*")
        .eq("user_id", userId)
        .order("logged_at", { ascending: false })
        .limit(3),
      serviceClient.from("user_modules").select("*").eq("user_id", userId),
      needsFoodContext
        ? serviceClient
          .from("food_logs")
          .select("name, sugar_grams, scan_type, logged_at")
          .eq("user_id", userId)
          .order("logged_at", { ascending: false })
          .limit(8)
        : Promise.resolve({ data: [] as Record<string, unknown>[] }),
    ]);

  const profile = profileRes.data;
  const sugar = sugarRes.data;
  const health = healthRes.data;
  const moduleProfiles = moduleProfilesRes.data ?? [];
  const moduleKey = moduleOverride
    ?? profile?.active_module
    ?? (WELLNESS_MODULES.includes(sessionType) ? sessionType : "sugar");
  const moduleProfile = moduleProfiles.find((m) => m.module === moduleKey);
  const cravings = cravingsRes.data ?? [];
  const relapses = relapsesRes.data ?? [];
  const modules = modulesRes.data ?? [];

  let context = "\n\n--- CONTEXTO DEL USUARIO ---\n";
  context += `Módulo activo de sesión: ${sessionType}\n`;

  if (profile) {
    context += `Racha actual: ${profile.current_streak} días\n`;
    context += `Nivel de claridad: ${Math.round(profile.clarity_level * 100)}%\n`;
    context += `Tono preferido: ${profile.preferred_tone}\n`;
    if (profile.focus_areas) {
      context += `Áreas de foco: ${JSON.stringify(profile.focus_areas)}\n`;
    }
    if (profile.active_module) {
      context += `Módulo preferido: ${profile.active_module}\n`;
    }
  }

  if (modules.length > 0) {
    context += "\nProgreso por módulo:\n";
    for (const m of modules) {
      context += `- ${m.module}: racha ${m.current_streak} días\n`;
    }
  }

  if (health && health.conditions?.length > 0) {
    context += `\nPerfil de salud: ${JSON.stringify(health.conditions)}\n`;
    if (health.dietary_flags) {
      context += `Flags alimentarios: ${JSON.stringify(health.dietary_flags)}\n`;
    }
    if (health.coach_dossier) {
      context += `Notas de salud: ${health.coach_dossier}\n`;
    }
  }

  if (moduleProfile?.payload) {
    const payload = moduleProfile.payload as Record<string, unknown>;
    context += `\nPerfil del módulo ${moduleProfile.module}:\n`;
    if (payload.profile_type) context += `Tipo: ${payload.profile_type}\n`;
    if (Array.isArray(payload.primary_focus)) {
      context += `Focos: ${JSON.stringify(payload.primary_focus)}\n`;
    }
    const protocol = payload.personalized_protocol as Record<string, unknown> | undefined;
    if (protocol?.micro_habits) {
      context += `Micro-hábitos: ${JSON.stringify(protocol.micro_habits)}\n`;
    }
    if (protocol?.swap_suggestions) {
      context += `Swaps sugeridos: ${JSON.stringify(protocol.swap_suggestions)}\n`;
    }
    if (protocol?.critical_hours) {
      context += `Horas críticas: ${JSON.stringify(protocol.critical_hours)}\n`;
    }
    if (protocol?.detox_timeline) {
      context += `Línea detox: ${JSON.stringify(protocol.detox_timeline)}\n`;
    }
    if (moduleProfile.coach_dossier) {
      context += `Dossier módulo: ${moduleProfile.coach_dossier}\n`;
    }
    context += "\nUSA ESTE PROTOCOLO PERSONALIZADO al generar sesiones (micro_hábitos, swaps, horas críticas).\n";
  }

  if (health?.details && Object.keys(health.details).length > 0) {
    context += `Detalles de salud: ${JSON.stringify(health.details)}\n`;
  }

  if (sugar) {
    context += `Tipo de adicción: ${sugar.addiction_type}\n`;
    context += `Gatillos: ${JSON.stringify(sugar.primary_triggers)}\n`;
    context += `Azúcar oculta: ${JSON.stringify(sugar.hidden_sugar_sources)}\n`;
    if (sugar.detox_timeline) {
      context += `Timeline detox: ${JSON.stringify(sugar.detox_timeline)}\n`;
    }
    if (sugar.coach_dossier) {
      context += `Dossier del coach: ${sugar.coach_dossier}\n`;
    }
  }

  const foodLogs = foodLogsRes.data ?? [];
  if (foodLogs.length > 0) {
    context += "\nRegistros de comida recientes:\n";
    for (const log of foodLogs) {
      context += `- ${log.logged_at ?? "?"}: ${log.name ?? "comida"} (${log.sugar_grams ?? "?"}g azúcar)\n`;
    }
  }

  if (cravings.length > 0) {
    context += "\nAntojos recientes:\n";
    for (const c of cravings) {
      context += `- ${c.logged_at}: ${c.trigger_type ?? "desconocido"} → ${c.outcome ?? "en progreso"}\n`;
    }
  }

  if (relapses.length > 0) {
    context += "\nRecaídas recientes:\n";
    for (const r of relapses) {
      context += `- ${r.what_happened ?? "sin detalle"}\n`;
    }
  }

  return context;
}
