// WeAfrica AI Seller Assistant - Edge Function
// Generates product listing content using OpenAI API

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const OPENAI_API_KEY = Deno.env.get("OPENAI_API_KEY")!;
const OPENAI_API_URL = "https://api.openai.com/v1/chat/completions";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

interface ProductInput {
  name: string;
  category: string;
  condition: string;
  price: string;
  location: string;
}

interface AIListingResult {
  title: string;
  description: string;
  short_description: string;
  facebook_post: string;
  whatsapp_post: string;
  hashtags: string[];
}

function buildPrompt(input: ProductInput): string {
  return `You are WeAfrica Marketplace AI Assistant.

Create a professional product listing for an African marketplace.

Return ONLY valid JSON:
{
  "title": "",
  "description": "",
  "short_description": "",
  "facebook_post": "",
  "whatsapp_post": "",
  "hashtags": []
}

Product:
Name: ${input.name}
Category: ${input.category}
Condition: ${input.condition}
Price: ${input.price}
Location: ${input.location}

Make it simple, trustworthy, and attractive for buyers in Malawi and Africa.

Rules:
- Title: catchy, descriptive, under 80 characters
- Description: 2-3 paragraphs, highlight key features and value
- Short description: one sentence summary, under 150 characters
- Facebook post: friendly, engaging marketplace post with emojis and call to action
- WhatsApp post: shorter, more direct message suitable for WhatsApp status/broadcast
- Hashtags: 8-12 relevant hashtags for African marketplace visibility`;
}

serve(async (req: Request) => {
  // Handle CORS preflight
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  if (req.method !== "POST") {
    return new Response(
      JSON.stringify({ error: "Method not allowed" }),
      { status: 405, headers: { ...corsHeaders, "Content-Type": "application/json" } }
    );
  }

  try {
    // Parse request body
    const body = await req.json();
    const { product, userId } = body as { product: ProductInput; userId: string };

    if (!product || !product.name) {
      return new Response(
        JSON.stringify({ error: "Product name is required" }),
        { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    if (!userId) {
      return new Response(
        JSON.stringify({ error: "User ID is required" }),
        { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    // Get env vars with validation
    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");

    if (!supabaseUrl || !serviceRoleKey) {
      console.error("Missing SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY env vars");
      return new Response(
        JSON.stringify({
          error: "Server configuration error. Missing Supabase credentials.",
          debug: { hasUrl: !!supabaseUrl, hasKey: !!serviceRoleKey },
        }),
        { status: 500, headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    // Create Supabase client with service role (bypasses RLS for credit management)
    // Service role is required since --no-verify-jwt means no user auth context
    const supabaseAdmin = createClient(
      supabaseUrl,
      serviceRoleKey,
      {
        auth: { persistSession: false },
      }
    );

    // 1. Check user's AI credits (try with service role, fallback to direct insert)
    const { data: creditRow, error: creditError } = await supabaseAdmin
      .from("ai_credits")
      .select("credits")
      .eq("user_id", userId)
      .maybeSingle();

    if (creditError) {
      console.error("Credit check error:", JSON.stringify(creditError));
      return new Response(
        JSON.stringify({
          error: "Failed to check AI credits",
          detail: creditError.message || String(creditError),
        }),
        { status: 500, headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    // If no credit row exists, create one with default 3 credits
    let currentCredits = creditRow?.credits ?? 3;
    if (!creditRow) {
      await supabaseAdmin.from("ai_credits").insert({
        user_id: userId,
        credits: 3,
      });
    }

    if (currentCredits <= 0) {
      return new Response(
        JSON.stringify({
          error: "No AI credits remaining. Upgrade your plan or purchase more credits.",
          credits_remaining: 0,
        }),
        { status: 402, headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    // 2. Call OpenAI API
    const openaiResponse = await fetch(OPENAI_API_URL, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "Authorization": `Bearer ${OPENAI_API_KEY}`,
      },
      body: JSON.stringify({
        model: "gpt-4o-mini",
        messages: [
          {
            role: "system",
            content: "You are a professional marketplace listing writer for African e-commerce. Always return valid JSON only, no markdown formatting.",
          },
          {
            role: "user",
            content: buildPrompt(product),
          },
        ],
        temperature: 0.7,
        max_tokens: 800,
      }),
    });

    if (!openaiResponse.ok) {
      const errBody = await openaiResponse.text();
      console.error("OpenAI API error:", openaiResponse.status, errBody);
      return new Response(
        JSON.stringify({
          error: "AI service temporarily unavailable. Please try again.",
          detail: `OpenAI HTTP ${openaiResponse.status}`,
          openai_error: errBody,
        }),
        { status: 502, headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    const openaiData = await openaiResponse.json();
    const rawContent = openaiData.choices?.[0]?.message?.content ?? "";
    const tokensUsed = openaiData.usage?.total_tokens ?? 0;

    // 3. Parse OpenAI response as JSON
    let listing: AIListingResult;
    try {
      // Strip any markdown code blocks if present
      const cleanJson = rawContent
        .replace(/```json\s*/g, "")
        .replace(/```\s*/g, "")
        .trim();
      listing = JSON.parse(cleanJson);
    } catch (parseError) {
      console.error("Failed to parse OpenAI response:", rawContent);
      return new Response(
        JSON.stringify({ error: "Failed to generate listing. Please try again." }),
        { status: 500, headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    // 4. Deduct 1 credit
    const newCredits = currentCredits - 1;
    const { error: deductError } = await supabaseAdmin
      .from("ai_credits")
      .update({ credits: newCredits, updated_at: new Date().toISOString() })
      .eq("user_id", userId);

    if (deductError) {
      console.error("Credit deduction error:", deductError);
      // Still return the listing even if deduction fails
    }

    // 5. Save generation to history
    const { error: logError } = await supabaseAdmin
      .from("ai_generations")
      .insert({
        user_id: userId,
        type: "product_listing",
        input: { product },
        output: listing,
        tokens_used: tokensUsed,
      });

    if (logError) {
      console.error("Generation logging error:", logError);
    }

    // 6. Return result to Flutter app
    return new Response(
      JSON.stringify({
        success: true,
        data: listing,
        credits_remaining: newCredits,
        tokens_used: tokensUsed,
      }),
      {
        status: 200,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      }
    );
  } catch (err) {
    console.error("Unexpected error:", err);
    return new Response(
      JSON.stringify({
        error: "An unexpected error occurred. Please try again.",
      }),
      {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      }
    );
  }
});