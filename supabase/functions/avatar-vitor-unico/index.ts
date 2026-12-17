// Desativada: usada uma vez em 17/12/2026 (foto do Vitor).
Deno.serve(() => new Response(JSON.stringify({ error: 'desativada' }), { status: 410, headers: { 'Content-Type': 'application/json' } }))
