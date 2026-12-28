// Ponte essência PLAT ↔ eSIS (28/12/2026).
// O Painel do Método chama esta função para: ver se a mentorada conectou o eSIS (status), conectar com o login do
// eSIS (conectar), desconectar, ler/gravar o financeiro do eSIS dela (fin_*) e ver os Protocolos Assistenciais
// e os POPs que ela já tem no eSIS (pae_listar, pop_listar, só leitura). Nada é copiado: os pedidos fin_* são
// repassados à função ponte-plat do eSIS (servidor a servidor, x-esis-token = integracao_config.esis_sync_token).
// Só a própria mentorada vê e grava o paciente dos lançamentos; para a equipe, o paciente nunca sai do eSIS.
// A senha do eSIS só é usada para conferir o login, no momento de conectar, e não é guardada.
import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";

const ESIS_URL = "https://fmhowiqttceeuvcphcny.supabase.co";
const ESIS_ANON = "sb_publishable_b_pFKPHJfRqFSKyGjY-SjQ_yj1JhVak";
const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json = (b: unknown, s = 200) => new Response(JSON.stringify(b), { status: s, headers: { ...CORS, "Content-Type": "application/json" } });

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: CORS });
  if (req.method !== "POST") return json({ error: "method_not_allowed" }, 405);
  const url = Deno.env.get("SUPABASE_URL")!;
  const userClient = createClient(url, Deno.env.get("SUPABASE_ANON_KEY")!, { global: { headers: { Authorization: req.headers.get("Authorization") || "" } } });
  const admin = createClient(url, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const { data: u } = await userClient.auth.getUser();
  if (!u?.user) return json({ error: "unauthorized" }, 401);
  const b = await req.json().catch(() => ({} as any));
  const sid = String(b.student_id || "");
  if (!/^[0-9a-f-]{36}$/i.test(sid)) return json({ error: "invalid" }, 400);
  const [{ data: area }, { data: staff }] = await Promise.all([userClient.rpc("aluno_area"), userClient.rpc("is_staff")]);
  const ehDono = area === sid;
  if (!ehDono && !staff) return json({ error: "forbidden" }, 403);
  const acao = String(b.acao || "");

  const { data: vin } = await admin.from("esis_vinculos").select("*").eq("student_id", sid).maybeSingle();
  if (acao === "status") return json({ conectado: !!vin, esis_email: vin?.esis_email || null, conectado_em: vin?.conectado_em || null, dono: ehDono });

  const { data: cfg } = await admin.from("integracao_config").select("value").eq("key", "esis_sync_token").maybeSingle();
  if (!cfg?.value) return json({ error: "sem_token" }, 500);
  const ponte = async (corpo: unknown) => {
    const r = await fetch(ESIS_URL + "/functions/v1/ponte-plat", { method: "POST", headers: { "Content-Type": "application/json", "x-esis-token": cfg.value }, body: JSON.stringify(corpo) });
    const j = await r.json().catch(() => ({}));
    if (!r.ok) throw new Error(j?.error || ("eSIS " + r.status));
    return j;
  };

  try {
    if (acao === "conectar") {
      if (!ehDono) return json({ error: "so_a_mentorada" }, 403);
      const email = String(b.email || "").trim().toLowerCase(), senha = String(b.senha || "");
      if (!email || !senha) return json({ error: "login" }, 400);
      const r = await fetch(ESIS_URL + "/auth/v1/token?grant_type=password", { method: "POST", headers: { "Content-Type": "application/json", apikey: ESIS_ANON }, body: JSON.stringify({ email, password: senha }) });
      const j = await r.json().catch(() => ({}));
      if (!r.ok || !j?.user?.id) return json({ error: "login" }, 400);
      const { owner_id } = await ponte({ acao: "resolver_owner", user_id: j.user.id });
      const { error } = await admin.from("esis_vinculos").upsert({ student_id: sid, esis_owner_id: owner_id, esis_email: email, conectado_em: new Date().toISOString() });
      if (error) throw error;
      return json({ conectado: true, esis_email: email });
    }
    if (acao === "desconectar") {
      if (!ehDono) return json({ error: "so_a_mentorada" }, 403);
      await admin.from("esis_vinculos").delete().eq("student_id", sid);
      return json({ conectado: false });
    }
    if (/^fin_/.test(acao) || acao === "pae_listar" || acao === "pop_listar") {
      if (!vin) return json({ error: "nao_conectado" }, 400);
      const corpo = { ...b, acao, owner_id: vin.esis_owner_id, incluir_paciente: ehDono };
      delete (corpo as any).student_id;
      return json(await ponte(corpo));
    }
    return json({ error: "acao_desconhecida" }, 400);
  } catch (e) {
    return json({ error: String((e as any)?.message || e) }, 500);
  }
});
