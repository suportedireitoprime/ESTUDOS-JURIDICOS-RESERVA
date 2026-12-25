// FCM compartilhado do push, preparo de 2026-12-24.
// A credencial da conta de servico mora so no ambiente do
// servidor Estudos, nunca no aplicativo, no GitHub ou no chat.
// Ordem de leitura, primeira que existir vale:
// 1. FCM_ESTUDOS_SERVICE_ACCOUNT_JSON_BASE64, arquivo inteiro
//    em base64, caminho seguro para gravar no .env da VPS.
// 2. FCM_ESTUDOS_SERVICE_ACCOUNT_JSON, JSON em uma linha.
// 3. FCM_SERVICE_ACCOUNT_JSON, nome antigo de reserva.
// Credencial ausente, quebrada ou de outro formato devolve
// null e quem chama nao reivindica envio nenhum.

// deno-lint-ignore no-explicit-any
type Json = any;

function env(nome: string): string {
  return (Deno.env.get(nome) ?? "").trim();
}

export function credencialFcm(): Json | null {
  const base64 = env("FCM_ESTUDOS_SERVICE_ACCOUNT_JSON_BASE64");
  const bruto = base64
    ? (() => {
      try {
        return atob(base64.replace(/\s+/g, ""));
      } catch {
        return "";
      }
    })()
    : env("FCM_ESTUDOS_SERVICE_ACCOUNT_JSON") ||
      env("FCM_SERVICE_ACCOUNT_JSON");
  if (!bruto) return null;
  try {
    const sa = JSON.parse(bruto);
    // Conta de servico de verdade tem os tres campos. Arquivo
    // trocado, por exemplo google-services.json do cliente no
    // lugar da conta de servico, cai aqui e nao queima trava.
    if (
      !sa?.project_id || !sa?.client_email ||
      !String(sa?.private_key ?? "").includes("PRIVATE KEY")
    ) {
      return null;
    }
    return sa;
  } catch {
    return null;
  }
}

export async function tokenAcessoFcm(sa: Json): Promise<string> {
  const agora = Math.floor(Date.now() / 1000);
  const enc = (o: unknown) =>
    btoa(JSON.stringify(o)).replace(/=/g, "").replace(/\+/g, "-")
      .replace(/\//g, "_");
  const unsigned = `${enc({ alg: "RS256", typ: "JWT" })}.${enc({
    iss: sa.client_email,
    scope: "https://www.googleapis.com/auth/firebase.messaging",
    aud: "https://oauth2.googleapis.com/token",
    exp: agora + 3600,
    iat: agora,
  })}`;
  const pem = String(sa.private_key)
    .replace(/-----BEGIN PRIVATE KEY-----/, "")
    .replace(/-----END PRIVATE KEY-----/, "")
    .replace(/\s+/g, "");
  const der = Uint8Array.from(atob(pem), (c) => c.charCodeAt(0));
  const chave = await crypto.subtle.importKey(
    "pkcs8",
    der,
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const sig = new Uint8Array(
    await crypto.subtle.sign(
      "RSASSA-PKCS1-v1_5",
      chave,
      new TextEncoder().encode(unsigned),
    ),
  );
  const sigB64 = btoa(String.fromCharCode(...sig))
    .replace(/=/g, "").replace(/\+/g, "-").replace(/\//g, "_");
  const r = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body:
      `grant_type=urn:ietf:params:oauth:grant-type:jwt-bearer&assertion=${unsigned}.${sigB64}`,
  });
  const j = await r.json().catch(() => ({}));
  if (!r.ok || !j.access_token) throw new Error("oauth_fcm");
  return j.access_token;
}

/// Token morto de verdade: aplicativo desinstalado ou registro
/// apagado. INVALID_ARGUMENT sozinho nao invalida, porque ele
/// tambem aparece quando o erro esta na mensagem enviada.
export function tokenMortoFcm(detalhe: string): boolean {
  return detalhe.includes("UNREGISTERED") ||
    detalhe.includes("registration-token-not-registered") ||
    detalhe.includes("SENDER_ID_MISMATCH");
}

/// Log de contagem do push, sem token, sem credencial e sem
/// identificar pessoa. Vai para o log do estudos-functions.
export function logPush(evento: string, dados: Record<string, unknown>): void {
  console.log(JSON.stringify({ push: evento, ...dados }));
}
