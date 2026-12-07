// Edge Function "enviar-push"
// La llama un Database Webhook cada vez que se inserta una fila en
// public.notificaciones y manda la notificación a los teléfonos del usuario
// con Firebase Cloud Messaging (API HTTP v1).
//
// Secretos necesarios (Supabase › Edge Functions › Secrets):
//   FCM_SERVICE_ACCOUNT = contenido COMPLETO del JSON de la cuenta de servicio
//                         de Firebase (Configuración › Cuentas de servicio).
// SUPABASE_URL y SUPABASE_SERVICE_ROLE_KEY ya existen por defecto.

import { createClient } from "jsr:@supabase/supabase-js@2";

type Notificacion = {
  id: string;
  usuario_id: string;
  titulo: string;
  cuerpo: string;
  datos: Record<string, unknown>;
};

const cuenta = JSON.parse(Deno.env.get("FCM_SERVICE_ACCOUNT") ?? "{}");
const supabase = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
);

function base64url(bytes: Uint8Array): string {
  let texto = "";
  for (const b of bytes) texto += String.fromCharCode(b);
  return btoa(texto).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

function pemABytes(pem: string): ArrayBuffer {
  const limpio = pem
    .replace("-----BEGIN PRIVATE KEY-----", "")
    .replace("-----END PRIVATE KEY-----", "")
    .replace(/\s+/g, "");
  const binario = atob(limpio);
  const bytes = new Uint8Array(binario.length);
  for (let i = 0; i < binario.length; i++) bytes[i] = binario.charCodeAt(i);
  return bytes.buffer;
}

let tokenGoogle: { valor: string; vence: number } | null = null;

// Token de acceso de Google firmado con la cuenta de servicio (JWT RS256).
async function obtenerTokenGoogle(): Promise<string> {
  const ahora = Math.floor(Date.now() / 1000);
  if (tokenGoogle && tokenGoogle.vence > ahora + 60) return tokenGoogle.valor;

  const codificar = (o: unknown) =>
    base64url(new TextEncoder().encode(JSON.stringify(o)));
  const encabezado = codificar({ alg: "RS256", typ: "JWT" });
  const datos = codificar({
    iss: cuenta.client_email,
    scope: "https://www.googleapis.com/auth/firebase.messaging",
    aud: "https://oauth2.googleapis.com/token",
    iat: ahora,
    exp: ahora + 3600,
  });
  const sinFirma = `${encabezado}.${datos}`;
  const llave = await crypto.subtle.importKey(
    "pkcs8",
    pemABytes(cuenta.private_key),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const firma = new Uint8Array(
    await crypto.subtle.sign(
      "RSASSA-PKCS1-v1_5",
      llave,
      new TextEncoder().encode(sinFirma),
    ),
  );
  const respuesta = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: `${sinFirma}.${base64url(firma)}`,
    }),
  });
  const json = await respuesta.json();
  if (!json.access_token) throw new Error(`Google OAuth: ${JSON.stringify(json)}`);
  tokenGoogle = { valor: json.access_token, vence: ahora + 3500 };
  return json.access_token;
}

Deno.serve(async (req) => {
  try {
    const cuerpo = await req.json();
    const n: Notificacion | undefined = cuerpo.record;
    if (!n?.usuario_id) return new Response("sin registro", { status: 200 });

    const { data: dispositivos } = await supabase
      .from("dispositivos")
      .select("token")
      .eq("usuario_id", n.usuario_id);
    if (!dispositivos || dispositivos.length === 0) {
      return new Response("sin dispositivos", { status: 200 });
    }

    const acceso = await obtenerTokenGoogle();
    // FCM solo acepta textos en "data".
    const datos: Record<string, string> = { notificacion_id: n.id };
    for (const [k, v] of Object.entries(n.datos ?? {})) datos[k] = String(v);

    let enviados = 0;
    for (const { token } of dispositivos) {
      const r = await fetch(
        `https://fcm.googleapis.com/v1/projects/${cuenta.project_id}/messages:send`,
        {
          method: "POST",
          headers: {
            Authorization: `Bearer ${acceso}`,
            "Content-Type": "application/json",
          },
          body: JSON.stringify({
            message: {
              token,
              notification: { title: n.titulo, body: n.cuerpo },
              data: datos,
              android: { priority: "high" },
            },
          }),
        },
      );
      if (r.ok) {
        enviados++;
      } else {
        const error = await r.text();
        // Token viejo o de una app desinstalada: se borra.
        if (error.includes("UNREGISTERED") || error.includes("INVALID_ARGUMENT")) {
          await supabase.from("dispositivos").delete().eq("token", token);
        }
        console.error("FCM", r.status, error);
      }
    }
    return new Response(JSON.stringify({ enviados }), {
      headers: { "Content-Type": "application/json" },
    });
  } catch (e) {
    console.error(e);
    return new Response(String(e), { status: 500 });
  }
});
