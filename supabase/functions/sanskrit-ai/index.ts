import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors })
  if (req.method !== 'POST') return new Response(JSON.stringify({ error: 'Method not allowed' }), { status: 405, headers: { ...cors, 'Content-Type': 'application/json' } })

  const supabaseUrl = Deno.env.get('SUPABASE_URL')!
  const anonKey = Deno.env.get('SUPABASE_ANON_KEY')!
  const openAiKey = Deno.env.get('OPENAI_API_KEY')
  if (!openAiKey) return new Response(JSON.stringify({ error: 'AI service is not configured by the administrator.' }), { status: 503, headers: { ...cors, 'Content-Type': 'application/json' } })

  const authorization = req.headers.get('Authorization') ?? ''
  if (!authorization.startsWith('Bearer ')) return new Response(JSON.stringify({ error: 'Login required.' }), { status: 401, headers: { ...cors, 'Content-Type': 'application/json' } })
  const supabase = createClient(supabaseUrl, anonKey, { global: { headers: { Authorization: authorization } } })
  const { data: { user }, error: authError } = await supabase.auth.getUser()
  if (authError || !user) return new Response(JSON.stringify({ error: 'Invalid session.' }), { status: 401, headers: { ...cors, 'Content-Type': 'application/json' } })

  try {
    const body = await req.json()
    const messages = Array.isArray(body.messages) ? body.messages.slice(-16) : []
    const safeMessages = messages.filter((m: any) => ['user', 'assistant'].includes(m?.role) && typeof m?.content === 'string').map((m: any) => ({ role: m.role, content: m.content.slice(0, 6000) }))
    if (!safeMessages.length) return new Response(JSON.stringify({ error: 'Please enter a question.' }), { status: 400, headers: { ...cors, 'Content-Type': 'application/json' } })

    const response = await fetch('https://api.openai.com/v1/chat/completions', {
      method: 'POST',
      headers: { 'Authorization': `Bearer ${openAiKey}`, 'Content-Type': 'application/json' },
      body: JSON.stringify({
        model: Deno.env.get('OPENAI_MODEL') ?? 'gpt-4.1-mini',
        temperature: 0.25,
        max_tokens: 1400,
        messages: [
          { role: 'system', content: 'You are Sanskrit AI Assistant for Sanskrit Professional Network. Help with Sanskrit grammar, translation, vocabulary, literature, shlokas and learning. Be careful with sandhi, samasa, vibhakti and citations. Clearly state uncertainty; never invent a source or verse attribution. Reply in the language used by the user. For religious or academic claims, distinguish established facts from interpretation.' },
          ...safeMessages,
        ],
      }),
    })
    const data = await response.json()
    if (!response.ok) return new Response(JSON.stringify({ error: data?.error?.message ?? 'AI provider request failed.' }), { status: 502, headers: { ...cors, 'Content-Type': 'application/json' } })
    const answer = data?.choices?.[0]?.message?.content?.trim()
    if (!answer) throw new Error('Empty AI response')
    return new Response(JSON.stringify({ answer }), { headers: { ...cors, 'Content-Type': 'application/json' } })
  } catch (error) {
    return new Response(JSON.stringify({ error: String(error) }), { status: 500, headers: { ...cors, 'Content-Type': 'application/json' } })
  }
})
