import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { corsHeaders, handleCors } from "../_shared/cors.ts";
import { callClaude } from "../_shared/claude.ts";
import {
  createSupabaseClient,
  createServiceClient,
  getUserId,
  isUserPremium,
} from "../_shared/supabase.ts";

function buildFoodPrompt(health: {
  conditions?: string[];
  dietary_flags?: { gluten_free?: boolean; low_sodium?: boolean; low_gi?: boolean };
} | null): string {
  const conditions = health?.conditions ?? [];
  const flags = health?.dietary_flags ?? {};
  const base = `Eres un experto en nutrición práctica. Analiza el producto/comida.
Responde SOLO con JSON válido:
{
  "name": "nombre del producto",
  "sugar_grams": número estimado,
  "teaspoons_equivalent": número,
  "hidden_sugars": ["ingrediente1"],
  "carbs_grams": número o null,
  "fiber_grams": número o null,
  "sodium_mg": número o null,
  "glycemic_note": "low|medium|high|unknown",
  "allergen_flags": ["gluten"],
  "analysis": "explicación en español simple de 2-3 frases",
  "swap_suggestion": "alternativa más adecuada para este usuario",
  "health_rating": "low|medium|high"
}
Detecta sinónimos de azúcar: sacarosa, jarabe de maíz, maltodextrina, dextrosa, fructosa, glucosa, etc.`;

  const notes: string[] = [];
  if (conditions.some((c) => ["diabetes_t1", "diabetes_t2", "prediabetes", "pcos"].includes(c)) || flags.low_gi) {
    notes.push("Usuario con enfoque glucémico: destaca carbohidratos, fibra e impacto glucémico estimado. NO des consejo de insulina.");
  }
  if (conditions.includes("hypertension") || flags.low_sodium) {
    notes.push("Usuario con enfoque en sodio: destaca sodio (mg) y alternativas bajas en sal.");
  }
  if (conditions.includes("celiac") || flags.gluten_free) {
    notes.push("Usuario sin gluten: detecta gluten/trigo/cebada/centeno y alérgenos. Marca allergen_flags.");
  }

  if (notes.length === 0) return base;
  return `${base}\n\nCONTEXTO DEL USUARIO:\n${notes.join("\n")}`;
}

function buildShelfPrompt(health: {
  conditions?: string[];
  dietary_flags?: { gluten_free?: boolean; low_sodium?: boolean; low_gi?: boolean };
} | null): string {
  const conditions = health?.conditions ?? [];
  const flags = health?.dietary_flags ?? {};

  const userNotes: string[] = [];
  if (conditions.some((c) => ["diabetes_t1", "diabetes_t2", "prediabetes", "pcos"].includes(c)) || flags.low_gi) {
    userNotes.push("Prioriza bajo impacto glucémico: menos azúcar, más fibra.");
  }
  if (conditions.includes("hypertension") || flags.low_sodium) {
    userNotes.push("Penaliza productos altos en sodio.");
  }
  if (conditions.includes("celiac") || flags.gluten_free) {
    userNotes.push("Descarta del ranking productos con gluten (trigo, cebada, centeno) y márcalos.");
  }

  return `Eres un experto en nutrición práctica. En la imagen hay una ESTANTERÍA de supermercado con varios productos.
Identifica los productos visibles (máximo 8) y ordénalos de mejor a peor opción PARA ESTE USUARIO.
Usa lenguaje de bienestar: di «mejor opción para tu perfil», NUNCA «apto para diabéticos» ni claims médicos absolutos.
Responde SOLO con JSON válido:
{
  "products": [
    {
      "rank": 1,
      "name": "nombre del producto",
      "sugar_grams_per_100": número o null,
      "why": "1 frase: por qué este puesto para este usuario",
      "flags": ["gluten", "alto en azúcar"],
      "rating": "best|good|avoid"
    }
  ],
  "best_pick": "nombre del producto ganador",
  "summary": "1-2 frases en español: «De estos N, este: razón»"
}
Detecta sinónimos de azúcar (sacarosa, jarabe de maíz, maltodextrina, dextrosa...).
${userNotes.length > 0 ? `\nPERFIL DEL USUARIO:\n${userNotes.join("\n")}` : ""}`;
}

serve(async (req) => {
  const corsResponse = handleCors(req);
  if (corsResponse) return corsResponse;

  try {
    const authHeader = req.headers.get("Authorization");
    const supabase = createSupabaseClient(authHeader);
    const serviceClient = createServiceClient();
    const userId = await getUserId(supabase);

    const { text, scanType, barcode, imageBase64 } = await req.json();

    const [{ data: profile }, { data: healthProfile }] = await Promise.all([
      serviceClient
        .from("profiles")
        .select("is_premium, premium_expires_at")
        .eq("id", userId)
        .single(),
      serviceClient
        .from("health_profiles")
        .select("conditions, dietary_flags")
        .eq("user_id", userId)
        .maybeSingle(),
    ]);

    if (!isUserPremium(profile) && scanType !== "manual") {
      return new Response(
        JSON.stringify({ error: "Función premium", upgradeRequired: true }),
        { status: 403, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    // Modo estantería: ranking multi-producto, sin registro en food_logs
    if (scanType === "shelf") {
      if (!imageBase64) {
        return new Response(JSON.stringify({ error: "Imagen requerida para modo estantería" }), {
          status: 400,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }

      const shelfPrompt = buildShelfPrompt(healthProfile);
      const apiKey = Deno.env.get("ANTHROPIC_API_KEY");
      if (!apiKey) throw new Error("ANTHROPIC_API_KEY no configurada");

      const shelfResponse = await fetch("https://api.anthropic.com/v1/messages", {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "x-api-key": apiKey,
          "anthropic-version": "2023-06-01",
        },
        body: JSON.stringify({
          model: "claude-sonnet-4-20250514",
          max_tokens: 1024,
          messages: [{
            role: "user",
            content: [
              { type: "text", text: `${shelfPrompt}\n\nAnaliza esta foto de estantería.` },
              { type: "image", source: { type: "base64", media_type: "image/jpeg", data: imageBase64 } },
            ],
          }],
        }),
      });

      if (!shelfResponse.ok) {
        throw new Error(`Claude API error: ${shelfResponse.status}`);
      }

      const shelfData = await shelfResponse.json();
      const shelfText = shelfData.content?.find((b: { type: string }) => b.type === "text")?.text ?? "";

      let shelf;
      try {
        shelf = JSON.parse(shelfText.replace(/```json\n?|\n?```/g, "").trim());
      } catch {
        shelf = { products: [], best_pick: null, summary: shelfText };
      }

      return new Response(JSON.stringify({ shelf }), {
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const FOOD_ANALYSIS_PROMPT = buildFoodPrompt(healthProfile);

    let productInfo = text ?? "";

    if (barcode) {
      try {
        const offRes = await fetch(
          `https://world.openfoodfacts.org/api/v2/product/${barcode}.json`,
        );
        const offData = await offRes.json();
        if (offData.product) {
          const p = offData.product;
          productInfo = `Producto: ${p.product_name ?? "Desconocido"}
Azúcar: ${p.nutriments?.sugars ?? "?"}g por 100g
Carbohidratos: ${p.nutriments?.carbohydrates ?? "?"}g por 100g
Sodio: ${p.nutriments?.sodium ?? "?"}g por 100g
Ingredientes: ${p.ingredients_text ?? "No disponible"}`;
        }
      } catch {
        productInfo += `\nCódigo de barras: ${barcode}`;
      }
    }

    const messages = imageBase64
      ? [{
        role: "user" as const,
        content: [
          { type: "text", text: `${FOOD_ANALYSIS_PROMPT}\n\nAnaliza esta imagen de etiqueta/plato.` },
          { type: "image", source: { type: "base64", media_type: "image/jpeg", data: imageBase64 } },
        ],
      }]
      : [{ role: "user" as const, content: `${FOOD_ANALYSIS_PROMPT}\n\nDatos:\n${productInfo}` }];

    const apiKey = Deno.env.get("ANTHROPIC_API_KEY");
    if (!apiKey) throw new Error("ANTHROPIC_API_KEY no configurada");

    const response = await fetch("https://api.anthropic.com/v1/messages", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "x-api-key": apiKey,
        "anthropic-version": "2023-06-01",
      },
      body: JSON.stringify({
        model: "claude-sonnet-4-20250514",
        max_tokens: 512,
        messages,
      }),
    });

    if (!response.ok) {
      throw new Error(`Claude API error: ${response.status}`);
    }

    const data = await response.json();
    const textBlock = data.content?.find((b: { type: string }) => b.type === "text");
    const raw = textBlock?.text ?? "";

    let analysis;
    try {
      analysis = JSON.parse(raw.replace(/```json\n?|\n?```/g, "").trim());
    } catch {
      analysis = { name: "Producto", analysis: raw, sugar_grams: 0, hidden_sugars: [] };
    }

    const { data: foodLog } = await serviceClient
      .from("food_logs")
      .insert({
        user_id: userId,
        name: analysis.name ?? "Alimento",
        sugar_grams: analysis.sugar_grams,
        carbs_grams: analysis.carbs_grams ?? null,
        fiber_grams: analysis.fiber_grams ?? null,
        sodium_mg: analysis.sodium_mg ?? null,
        glycemic_note: analysis.glycemic_note ?? null,
        allergen_flags: analysis.allergen_flags ?? [],
        barcode: barcode ?? null,
        scan_type: scanType ?? "manual",
        hidden_sugars: analysis.hidden_sugars ?? [],
        ai_analysis: analysis.analysis,
      })
      .select()
      .single();

    return new Response(JSON.stringify({ analysis, foodLog }), {
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  } catch (error) {
    const msg = error instanceof Error ? error.message : "Error interno";
    return new Response(JSON.stringify({ error: msg }), {
      status: 500,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});
