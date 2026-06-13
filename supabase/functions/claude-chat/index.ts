import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { corsHeaders, handleCors } from "../_shared/cors.ts";
import { callClaude, getSystemPromptForSession, getSOSSystemPrompt, withLanguage, ClaudeMessage } from "../_shared/claude.ts";
import {
  createSupabaseClient,
  createServiceClient,
  getUserId,
  checkUsageLimits,
  incrementUsage,
  buildUserContext,
} from "../_shared/supabase.ts";

serve(async (req) => {
  const corsResponse = handleCors(req);
  if (corsResponse) return corsResponse;

  try {
    const authHeader = req.headers.get("Authorization");
    const supabase = createSupabaseClient(authHeader);
    const serviceClient = createServiceClient();
    const userId = await getUserId(supabase);

    const body = await req.json();
    const { message, conversationId, sessionType = "coach", module } = body;

    if (!message?.trim()) {
      return new Response(JSON.stringify({ error: "Mensaje requerido" }), {
        status: 400,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const usageType = sessionType === "sos" ? "sos" : "message";
    const { allowed, isPremium } = await checkUsageLimits(
      serviceClient,
      userId,
      usageType,
    );

    if (!allowed) {
      return new Response(
        JSON.stringify({
          error: "Límite diario alcanzado",
          upgradeRequired: true,
        }),
        { status: 429, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    const { data: profile } = await serviceClient
      .from("profiles")
      .select("active_module, language")
      .eq("id", userId)
      .single();

    const sosModule = module ?? profile?.active_module ?? "sugar";

    let convId = conversationId;
    if (!convId) {
      const { data: conv } = await serviceClient
        .from("conversations")
        .insert({ user_id: userId, session_type: sessionType })
        .select("id")
        .single();
      convId = conv?.id;
    }

    let cravingLogId: string | null = null;
    if (sessionType === "sos" && !conversationId) {
      const { data: log } = await serviceClient
        .from("craving_logs")
        .insert({
          user_id: userId,
          conversation_id: convId,
          trigger_type: sosModule,
          outcome: "in_progress",
          notes: message,
        })
        .select("id")
        .single();
      cravingLogId = log?.id ?? null;
    }

    await serviceClient.from("messages").insert({
      conversation_id: convId,
      user_id: userId,
      role: "user",
      content: message,
    });

    const { data: history } = await serviceClient
      .from("messages")
      .select("role, content")
      .eq("conversation_id", convId)
      .order("created_at", { ascending: true })
      .limit(20);

    const activeModule = module ?? profile?.active_module ?? "sugar";
    const userContext = await buildUserContext(serviceClient, userId, sessionType, activeModule);
    const basePrompt = sessionType === "sos"
      ? getSOSSystemPrompt(sosModule)
      : getSystemPromptForSession(sessionType);
    const systemPrompt = withLanguage(basePrompt + userContext, profile?.language);

    const claudeMessages: ClaudeMessage[] = (history ?? [])
      .filter((m: { role: string }) => m.role !== "system")
      .map((m: { role: string; content: string }) => ({
        role: m.role as "user" | "assistant",
        content: m.content,
      }));

    const assistantReply = await callClaude(systemPrompt, claudeMessages, {
      maxTokens: sessionType === "sos" ? 256 : 1024,
    });

    await serviceClient.from("messages").insert({
      conversation_id: convId,
      user_id: userId,
      role: "assistant",
      content: assistantReply,
    });

    await incrementUsage(serviceClient, userId, usageType);

    return new Response(
      JSON.stringify({
        reply: assistantReply,
        conversationId: convId,
        isPremium,
        cravingLogId,
      }),
      { headers: { ...corsHeaders, "Content-Type": "application/json" } },
    );
  } catch (error) {
    const msg = error instanceof Error ? error.message : "Error interno";
    return new Response(JSON.stringify({ error: msg }), {
      status: 500,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});
