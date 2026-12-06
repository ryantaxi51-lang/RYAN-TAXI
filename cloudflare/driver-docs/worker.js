const PROJECT = "ryan-taxi";
const ADMIN_EMAIL = "ryanadmin@ryantaxi.app";
const HEADERS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "Authorization,Content-Type",
  "Cache-Control": "no-store",
};
const reply = (value, status = 200) => new Response(JSON.stringify(value), {
  status,
  headers: { ...HEADERS, "Content-Type": "application/json" },
});
const decode = (value) => atob(
  value.replace(/-/g, "+").replace(/_/g, "/") +
  "=".repeat((4 - value.length % 4) % 4),
);

async function verifyFirebaseToken(request) {
  const authorization = request.headers.get("Authorization") || "";
  if (!authorization.startsWith("Bearer ")) throw 401;
  const parts = authorization.slice(7).split(".");
  if (parts.length !== 3) throw 401;
  const header = JSON.parse(decode(parts[0]));
  const claims = JSON.parse(decode(parts[1]));
  const now = Date.now() / 1000;

  if (
    header.alg !== "RS256" ||
    !header.kid ||
    claims.aud !== PROJECT ||
    claims.iss !== "https://securetoken.google.com/" + PROJECT ||
    !claims.sub ||
    claims.exp < now ||
    claims.iat > now + 60
  ) throw 401;

  const response = await fetch(
    "https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com",
  );
  if (!response.ok) throw 503;
  const keys = await response.json();
  const jwk = keys.keys.find((key) => key.kid === header.kid);
  if (!jwk) throw 401;
  const publicKey = await crypto.subtle.importKey(
    "jwk",
    jwk,
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["verify"],
  );
  const signature = Uint8Array.from(decode(parts[2]), (char) => char.charCodeAt(0));
  const valid = await crypto.subtle.verify(
    "RSASSA-PKCS1-v1_5",
    publicKey,
    signature,
    new TextEncoder().encode(parts[0] + "." + parts[1]),
  );
  if (!valid) throw 401;
  return claims;
}

export default {
  async fetch(request, env) {
    if (request.method === "OPTIONS") {
      return new Response(null, { status: 204, headers: HEADERS });
    }

    try {
      const user = await verifyFirebaseToken(request);
      const url = new URL(request.url);

      if (request.method === "POST" && url.pathname === "/upload") {
        const form = await request.formData();
        const file = form.get("file");
        const type = String(form.get("type") || "");
        const ownerUid = String(form.get("ownerUid") || user.sub);

        if (
          !(file instanceof File) ||
          !["profile", "vehicle_book", "licence", "identity_card"].includes(type) ||
          file.size < 1 ||
          file.size > 5 * 1024 * 1024
        ) return reply({ error: "invalid_upload" }, 400);

        if (ownerUid !== user.sub && user.email !== ADMIN_EMAIL) {
          return reply({ error: "forbidden" }, 403);
        }

        const extension = (file.name.split(".").pop() || "").toLowerCase();
        const contentType = {
          jpg: "image/jpeg",
          jpeg: "image/jpeg",
          png: "image/png",
          webp: "image/webp",
        }[extension];
        if (!contentType) return reply({ error: "invalid_type" }, 415);

        const key = ownerUid + "/" + type + "." + extension;
        await env.DRIVER_DOCS.put(key, file.stream(), {
          httpMetadata: { contentType },
          customMetadata: { ownerUid },
        });
        return reply({
          key,
          url: url.origin + "/file?key=" + encodeURIComponent(key),
        }, 201);
      }

      if (request.method === "GET" && url.pathname === "/file") {
        const key = url.searchParams.get("key") || "";
        const match = key.match(
          /^([A-Za-z0-9_-]{20,128})\/(profile|vehicle_book|licence|identity_card)\.(jpg|jpeg|png|webp)$/,
        );
        if (!match) return reply({ error: "invalid_key" }, 400);

        // Profile photos are visible to signed-in users. Identity documents
        // remain private to their owner and the verified administrator.
        if (
          match[2] !== "profile" &&
          user.sub !== match[1] &&
          user.email !== ADMIN_EMAIL
        ) return reply({ error: "forbidden" }, 403);

        const object = await env.DRIVER_DOCS.get(key);
        if (!object) return reply({ error: "not_found" }, 404);
        if (object.customMetadata?.ownerUid !== match[1]) {
          return reply({ error: "forbidden" }, 403);
        }

        const headers = new Headers(HEADERS);
        object.writeHttpMetadata(headers);
        headers.set("X-Content-Type-Options", "nosniff");
        return new Response(object.body, { headers });
      }

      return reply({ error: "not_found" }, 404);
    } catch (error) {
      const status = typeof error === "number" ? error : 500;
      return reply({
        error: status === 401
          ? "unauthorized"
          : status === 503
            ? "auth_unavailable"
            : "internal_error",
      }, status);
    }
  },
};
