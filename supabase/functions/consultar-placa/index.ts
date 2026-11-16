
import {
  createRemoteJWKSet,
  jwtVerify,
} from "npm:jose@6";

const FIREBASE_PROJECT_ID = "ironclad-automotive";

const FIREBASE_JWKS = createRemoteJWKSet(
  new URL(
    "https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com",
  ),
);

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json",
};

function jsonResponse(data: unknown, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: corsHeaders,
  });
}

Deno.serve(async (request: Request) => {
  // Permite a comunicação do Flutter Web.
  if (request.method === "OPTIONS") {
    return new Response("ok", {
      headers: corsHeaders,
    });
  }

  if (request.method !== "POST") {
    return jsonResponse(
      { message: "Método não permitido." },
      405,
    );
  }

  try {
    // 1. Verifica o token do Firebase Authentication.
    const authorization = request.headers.get("Authorization");

    if (!authorization?.startsWith("Bearer ")) {
      return jsonResponse(
        { message: "Usuário não autenticado." },
        401,
      );
    }

    const firebaseToken = authorization.substring(7);

    try {
      const { payload } = await jwtVerify(
        firebaseToken,
        FIREBASE_JWKS,
        {
          issuer: `https://securetoken.google.com/${FIREBASE_PROJECT_ID}`,
          audience: FIREBASE_PROJECT_ID,
        },
      );

      if (!payload.sub) {
        return jsonResponse(
          { message: "Token de usuário inválido." },
          401,
        );
      }
    } catch {
      return jsonResponse(
        { message: "Sessão inválida ou expirada." },
        401,
      );
    }

    // 2. Recebe e valida a placa.
    const body = await request.json();
    const plate = String(body.plate ?? "")
      .replace(/-/g, "")
      .trim()
      .toUpperCase();

    const plateRegex = /^[A-Z]{3}[0-9][A-Z0-9][0-9]{2}$/;

    if (!plateRegex.test(plate)) {
      return jsonResponse(
        { message: "Informe uma placa válida." },
        422,
      );
    }

    // 3. Recupera a chave protegida no Supabase.
    const apiKey = Deno.env.get("SIMPLES_API_KEY");

    if (!apiKey) {
      console.error("Segredo SIMPLES_API_KEY não configurado.");

      return jsonResponse(
        { message: "Serviço de consulta indisponível." },
        500,
      );
    }

    // 4. Consulta a Simples API.
    const apiResponse = await fetch(
      "https://api.simplesapi.com.br/v1/vehicle/plate",
      {
        method: "POST",
        headers: {
          "Authorization": `Bearer ${apiKey}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({ plate }),
      },
    );

    const responseData = await apiResponse.json();

    // 5. Trata os erros da API externa.
    if (!apiResponse.ok) {
      return jsonResponse(
        {
          message:
            responseData.message ??
            "Não foi possível consultar o veículo.",
          code: responseData.code ?? "VEHICLE_QUERY_ERROR",
        },
        apiResponse.status,
      );
    }

    // 6. Retorna os dados encontrados.
    return jsonResponse(responseData);
  } catch (error) {
    console.error("Erro na consulta de placa:", error);

    return jsonResponse(
      { message: "Erro interno ao consultar o veículo." },
      500,
    );
  }
});
