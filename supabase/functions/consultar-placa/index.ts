import { createRemoteJWKSet, jwtVerify } from "npm:jose@6";
import { createPlateHandler } from "./handler.ts";
import { makeReservation } from "./quota.ts";

const firebaseProject = Deno.env.get("FIREBASE_PROJECT_ID");
const firebaseKeys = createRemoteJWKSet(
  new URL(
    "https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com",
  ),
);
const allowedOrigins = new Set(
  (Deno.env.get("ALLOWED_WEB_ORIGINS") ?? "").split(",").map((value) =>
    value.trim()
  ).filter(Boolean),
);

async function isEmployee(token: string): Promise<string | false | null> {
  if (!firebaseProject) return null;
  try {
    const { payload } = await jwtVerify(token, firebaseKeys, {
      algorithms: ["RS256"],
      issuer: `https://securetoken.google.com/${firebaseProject}`,
      audience: firebaseProject,
      requiredClaims: ["exp", "iat", "sub", "auth_time"],
    });
    const now = Math.floor(Date.now() / 1000);
    if (
      !payload.sub || payload.sub.length > 128 ||
      typeof payload.iat !== "number" || payload.iat > now ||
      typeof payload.auth_time !== "number" || payload.auth_time > now
    ) return null;
    return payload.employee === true ? payload.sub : false;
  } catch {
    return null;
  }
}

const apiKey = Deno.env.get("SIMPLES_API_KEY");
Deno.serve(createPlateHandler({
  firebaseConfigured: Boolean(firebaseProject),
  allowedOrigins,
  isEmployee,
  reserve: makeReservation((name) => Deno.env.get(name)),
  lookup: Deno.env.get("PLATE_LOOKUP_ENABLED") === "true" && apiKey
    ? (plate) =>
      fetch("https://api.simplesapi.com.br/v1/vehicle/plate", {
        method: "POST",
        headers: {
          Authorization: `Bearer ${apiKey}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({ plate }),
        signal: AbortSignal.timeout(10000),
        redirect: "error",
      })
    : null,
}));
