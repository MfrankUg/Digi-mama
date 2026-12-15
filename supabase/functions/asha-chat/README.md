# DigiMama `asha-chat` Supabase Edge Function (Free Tier)

This serverless proxy keeps your Google Gemini API key **completely out of the Flutter APK** while powering real English AI conversations for Asha.

## 1. Prerequisites (100% Free Tier)
- A free [Google AI Studio](https://aistudio.google.com/) API key (no credit card required).
- A free [Supabase](https://supabase.com/) project (500,000 Edge Function calls/month free).

## 2. Deploy in 3 Commands
```powershell
supabase login
supabase link --project-ref YOUR_PROJECT_REF
supabase secrets set GEMINI_API_KEY=YOUR_AI_STUDIO_KEY GEMINI_MODEL=gemini-3.5-flash-lite
supabase functions deploy asha-chat --no-verify-jwt
```
*(Tip: If Google AI Studio lists a newer Flash model in your dashboard, update `GEMINI_MODEL` via `supabase secrets set` — no Flutter rebuild needed.)*

## 3. Run DigiMama Connected to Asha AI
```powershell
flutter run --dart-define=DIGIMAMA_AI_API_URL=https://YOUR_PROJECT_REF.supabase.co/functions/v1/asha-chat
```

> **Privacy Reminder:** Google AI Studio's free tier may log prompts for model improvement. Use synthetic demo profiles only (never real mothers' private medical data) on the free tier.
