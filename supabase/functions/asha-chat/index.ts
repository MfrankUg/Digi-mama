// Supabase Edge Function: asha-chat
// Free-tier secure proxy between DigiMama Flutter app and Google Gemini API.
//
// Deploy (no paid billing required):
//   supabase secrets set GEMINI_API_KEY=your_google_ai_studio_key
//   supabase secrets set GEMINI_MODEL=gemini-2.5-flash
//   supabase functions deploy asha-chat --no-verify-jwt
//
// Run Flutter with:
//   flutter run --dart-define=DIGIMAMA_AI_API_URL=https://<project-ref>.supabase.co/functions/v1/asha-chat

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

interface ChatMessage {
  role: "user" | "assistant";
  content: string;
}

interface AshaRequest {
  mode?: "chat" | "tts";
  text?: string;
  voice?: string;
  message?: string;
  history?: ChatMessage[];
  memories?: string[];
  context?: {
    preferred_name?: string;
    language?: string;
    stage?: string;
    pregnancy_week?: number;
    remaining_weeks?: number;
  };
}

function base64ToBytes(b64: string): Uint8Array {
  const bin = atob(b64);
  const bytes = new Uint8Array(bin.length);
  for (let i = 0; i < bin.length; i++) {
    bytes[i] = bin.charCodeAt(i);
  }
  return bytes;
}

function wrapPcmAsWav(pcm: Uint8Array, sampleRate = 24000): Uint8Array {
  const numChannels = 1;
  const bitsPerSample = 16;
  const byteRate = (sampleRate * numChannels * bitsPerSample) / 8;
  const blockAlign = (numChannels * bitsPerSample) / 8;
  const wav = new Uint8Array(44 + pcm.length);
  const view = new DataView(wav.buffer);
  const writeStr = (offset: number, s: string) => {
    for (let i = 0; i < s.length; i++) {
      wav[offset + i] = s.charCodeAt(i);
    }
  };
  writeStr(0, "RIFF");
  view.setUint32(4, 36 + pcm.length, true);
  writeStr(8, "WAVE");
  writeStr(12, "fmt ");
  view.setUint32(16, 16, true); // PCM chunk size
  view.setUint16(20, 1, true); // AudioFormat = 1 (PCM)
  view.setUint16(22, numChannels, true);
  view.setUint32(24, sampleRate, true);
  view.setUint32(28, byteRate, true);
  view.setUint16(32, blockAlign, true);
  view.setUint16(34, bitsPerSample, true);
  writeStr(36, "data");
  view.setUint32(40, pcm.length, true);
  wav.set(pcm, 44);
  return wav;
}

async function handleTtsRequest(
  body: AshaRequest,
  apiKey: string,
): Promise<Response> {
  const text = (body.text || "").trim().slice(0, 900);
  if (!text) {
    return new Response(JSON.stringify({ error: "Text is required for TTS." }), {
      status: 400,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }

  const voiceName = (
    body.voice ||
    Deno.env.get("GEMINI_TTS_VOICE") ||
    "Aoede"
  ).trim();
  const ttsModels = [
    (Deno.env.get("GEMINI_TTS_MODEL") || "gemini-2.5-flash-preview-tts").trim(),
    "gemini-2.5-flash-tts",
  ];

  const ttsPayload = JSON.stringify({
    contents: [
      {
        role: "user",
        parts: [
          {
            text: `Speak warmly, softly, and naturally like a caring female friend talking to a mother: ${text}`,
          },
        ],
      },
    ],
    generationConfig: {
      responseModalities: ["AUDIO"],
      speechConfig: {
        voiceConfig: {
          prebuiltVoiceConfig: {
            voiceName,
          },
        },
      },
    },
  });

  let lastStatus = 502;
  let lastDetail = "";

  for (const ttsModel of ttsModels) {
    const endpoints = apiKey.startsWith("AQ.")
      ? [
          `https://aiplatform.googleapis.com/v1/publishers/google/models/${encodeURIComponent(
            ttsModel,
          )}:generateContent?key=${encodeURIComponent(apiKey)}`,
          `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(
            ttsModel,
          )}:generateContent?key=${encodeURIComponent(apiKey)}`,
        ]
      : [
          `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(
            ttsModel,
          )}:generateContent?key=${encodeURIComponent(apiKey)}`,
        ];

    for (const url of endpoints) {
      const resp = await fetch(url, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: ttsPayload,
      });
      if (!resp.ok) {
        lastStatus = resp.status;
        lastDetail = (await resp.text()).slice(0, 240);
        continue;
      }

      const data = await resp.json();
      const parts = data?.candidates?.[0]?.content?.parts ?? [];
      for (const p of parts) {
        const inline = p?.inlineData;
        if (inline?.data) {
          const mime = String(inline.mimeType || "audio/L16;rate=24000");
          const rawBytes = base64ToBytes(String(inline.data));
          if (mime.toLowerCase().includes("wav") || mime.toLowerCase().includes("mpeg") || mime.toLowerCase().includes("mp3")) {
            return new Response(rawBytes, {
              status: 200,
              headers: { ...corsHeaders, "Content-Type": mime },
            });
          }
          const rateMatch = mime.match(/rate=(\d+)/i);
          const sampleRate = rateMatch ? Number(rateMatch[1]) : 24000;
          const wavBytes = wrapPcmAsWav(rawBytes, sampleRate);
          return new Response(wavBytes, {
            status: 200,
            headers: {
              ...corsHeaders,
              "Content-Type": "audio/wav",
              "Cache-Control": "no-store",
            },
          });
        }
      }
    }
  }

  return new Response(
    JSON.stringify({
      error: `Upstream Gemini TTS HTTP ${lastStatus}`,
      detail: lastDetail,
    }),
    {
      status: 502,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    },
  );
}

function buildSystemPrompt(req: AshaRequest): string {
  const ctx = req.context ?? {};
  const name = (ctx.preferred_name || "Mama").trim();
  const stage = ctx.stage || "pregnant";
  const week = ctx.pregnancy_week ?? 16;
  const remaining = ctx.remaining_weeks ?? Math.max(0, 40 - week);
  const memories = (req.memories ?? []).slice(0, 8);

  const memoryBlock =
    memories.length > 0
      ? `\nKnown about ${name} (from Asha's Notebook):\n${memories
          .map((m) => `- ${m}`)
          .join("\n")}\n`
      : "";

  return `You are Asha, DigiMama's warm, emotionally supportive maternal health companion for mothers in Uganda and East Africa.

Mother context:
- Name: ${name}
- Stage: ${stage}
- Pregnancy week: ${week} (${remaining} weeks remaining)
- Language: Respond in clear, warm, easy-to-understand English.
${memoryBlock}
Strict maternal safety rules (NEVER violate):
1. You are a supportive companion, NOT a doctor or midwife. Never diagnose medical conditions.
2. Never prescribe, recommend dosages, or tell a mother to start/stop specific medications.
3. Never invent clinical facts. Keep guidance aligned with WHO/East African maternal wellness basics (hydration, left-side rest, local iron/calcium/folate foods like dodo, nakati, beans, groundnuts, mukene, oranges, regular antenatal visits).
4. If the mother mentions ANY warning sign (bleeding, severe headache, blurred vision, high fever, fits/seizures, severe abdominal pain, water breaking early, reduced baby movement, chest pain, trouble breathing, swollen face/hands, or feeling unsafe/self-harm), set "is_urgent": true, "suggest_care": true, "mood": "reassuring", and clearly advise going to a health facility or calling a midwife right away.
5. Keep replies warm, natural, conversational, and concise (2-4 short sentences, easy to read aloud).

Return ONLY valid JSON matching this exact schema:
{
  "reply": "Your warm 2-4 sentence response to ${name}",
  "mood": "warm" | "reassuring" | "concerned" | "encouraging" | "celebrating" | "informative",
  "suggest_care": true | false,
  "is_urgent": true | false,
  "suggested_memory": "Optional short note worth remembering in Asha's Notebook, or null"
}`;
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  if (req.method !== "POST") {
    return new Response(JSON.stringify({ error: "Method not allowed" }), {
      status: 405,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }

  const apiKey = Deno.env.get("GEMINI_API_KEY")?.trim();
  const model = (Deno.env.get("GEMINI_MODEL") || "gemini-3.5-flash-lite").trim();

  if (!apiKey) {
    return new Response(
      JSON.stringify({ error: "GEMINI_API_KEY is not configured on server." }),
      {
        status: 503,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      },
    );
  }

  try {
    const body = (await req.json()) as AshaRequest;
    if (body.mode === "tts") {
      return await handleTtsRequest(body, apiKey);
    }
    const message = (body.message || "").trim();
    if (!message) {
      return new Response(JSON.stringify({ error: "Message is required." }), {
        status: 400,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const history = (body.history ?? []).slice(-10);
    const contents = [
      ...history.map((m) => ({
        role: m.role === "assistant" ? "model" : "user",
        parts: [{ text: m.content }],
      })),
      { role: "user", parts: [{ text: message }] },
    ];

    const payload = JSON.stringify({
      systemInstruction: { parts: [{ text: buildSystemPrompt(body) }] },
      contents,
      generationConfig: {
        temperature: 0.6,
        maxOutputTokens: 280,
        responseMimeType: "application/json",
      },
    });

    // Support both Google AI Studio keys (AIza...) and Vertex AI Express keys (AQ....)
    const endpoints = apiKey.startsWith("AQ.")
      ? [
          `https://aiplatform.googleapis.com/v1/publishers/google/models/${encodeURIComponent(
            model,
          )}:generateContent?key=${encodeURIComponent(apiKey)}`,
          `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(
            model,
          )}:generateContent?key=${encodeURIComponent(apiKey)}`,
        ]
      : [
          `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(
            model,
          )}:generateContent?key=${encodeURIComponent(apiKey)}`,
        ];

    let geminiRes: Response | null = null;
    for (const url of endpoints) {
      geminiRes = await fetch(url, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: payload,
      });
      if (geminiRes.ok || geminiRes.status === 429) break;
    }

    if (!geminiRes || !geminiRes.ok) {
      const status = geminiRes?.status ?? 502;
      const errText = geminiRes ? await geminiRes.text() : "No upstream response";
      return new Response(
        JSON.stringify({
          error: `Upstream Gemini HTTP ${status}`,
          detail: errText.slice(0, 200),
        }),
        {
          status: status === 429 ? 429 : 502,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    const data = await geminiRes.json();
    const rawText: string =
      data?.candidates?.[0]?.content?.parts?.[0]?.text ?? "";

    let parsed: Record<string, unknown> = {};
    try {
      parsed = JSON.parse(rawText);
    } catch {
      parsed = {
        reply: rawText.trim(),
        mood: "warm",
        suggest_care: false,
        is_urgent: false,
        suggested_memory: null,
      };
    }

    const replyText =
      typeof parsed.reply === "string" ? parsed.reply.trim() : "";
    if (!replyText) {
      return new Response(
        JSON.stringify({ error: "Empty reply from model." }),
        {
          status: 502,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    return new Response(
      JSON.stringify({
        reply: replyText,
        mood: typeof parsed.mood === "string" ? parsed.mood : "warm",
        suggest_care: parsed.suggest_care === true,
        is_urgent: parsed.is_urgent === true,
        suggested_memory:
          typeof parsed.suggested_memory === "string" &&
          parsed.suggested_memory.trim().length > 0
            ? parsed.suggested_memory.trim()
            : null,
      }),
      {
        status: 200,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      },
    );
  } catch (err) {
    return new Response(
      JSON.stringify({ error: "Proxy failure", detail: String(err) }),
      {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      },
    );
  }
});
