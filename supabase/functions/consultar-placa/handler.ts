const vehicleFields = [
  "brand",
  "make",
  "marca",
  "model",
  "modelo",
  "model_year",
  "modelYear",
  "anoModelo",
  "year",
  "ano",
  "color",
  "cor",
  "fuel",
  "fuel_type",
  "combustivel",
  "combustível",
];

export function createPlateHandler({
  firebaseConfigured,
  allowedOrigins,
  isEmployee,
  reserve,
  lookup,
}: {
  firebaseConfigured: boolean;
  allowedOrigins: ReadonlySet<string>;
  isEmployee: (token: string) => Promise<string | false | null>;
  reserve: ((uid: string) => Promise<boolean>) | null;
  lookup: ((plate: string) => Promise<Response>) | null;
}) {
  return async (request: Request): Promise<Response> => {
    const origin = request.headers.get("Origin");
    const headers = new Headers({
      "Content-Type": "application/json",
      "Cache-Control": "no-store",
      "Vary": "Origin",
      "Access-Control-Allow-Headers":
        "authorization, x-client-info, apikey, content-type",
      "Access-Control-Allow-Methods": "POST, OPTIONS",
    });

    const json = (data: unknown, status: number) =>
      new Response(JSON.stringify(data), { status, headers });

    if (origin) {
      if (!allowedOrigins.has(origin)) {
        return json({ message: "Origem não permitida." }, 403);
      }
      headers.set("Access-Control-Allow-Origin", origin);
    }

    if (request.method === "OPTIONS") {
      return new Response(null, { status: 204, headers });
    }
    if (request.method !== "POST") {
      return json({ message: "Método não permitido." }, 405);
    }
    if (!firebaseConfigured) {
      return json({ message: "Serviço de consulta indisponível." }, 503);
    }

    const token = request.headers.get("Authorization")?.match(/^Bearer (\S+)$/i)
      ?.[1];
    const employee = token ? await isEmployee(token) : null;
    if (employee === null) {
      return json({ message: "Sessão inválida ou expirada." }, 401);
    }
    if (!employee) {
      return json({ message: "Consulta restrita a funcionários." }, 403);
    }

    const body = await request.json().catch(() => null);
    const plate = typeof body?.plate === "string"
      ? body.plate.replace(/[- ]/g, "").trim().toUpperCase()
      : "";
    if (!/^[A-Z]{3}[0-9][A-Z0-9][0-9]{2}$/.test(plate)) {
      return json({ message: "Informe uma placa válida." }, 422);
    }

    if (!lookup || !reserve) {
      return json({ message: "Serviço de consulta indisponível." }, 503);
    }

    try {
      if (!await reserve(employee)) {
        return json({
          message: "Limite de consultas atingido. Tente mais tarde.",
        }, 429);
      }
    } catch {
      console.error("vehicle_lookup_quota_unavailable");
      return json({ message: "Serviço de consulta indisponível." }, 503);
    }

    try {
      const upstream = await lookup(plate);

      if (upstream.status === 402) {
        return json(
          { message: "Consulta indisponível por falta de créditos." },
          402,
        );
      }
      if (upstream.status === 429) {
        return json({
          message: "Limite de consultas atingido. Tente mais tarde.",
        }, 429);
      }
      if (upstream.status === 404) {
        return json({ message: "Veículo não encontrado." }, 404);
      }
      if (!upstream.ok) {
        return json({ message: "Não foi possível consultar o veículo." }, 502);
      }

      const data = await upstream.json();
      const info = data?.vehicle_info;
      if (!info || typeof info !== "object" || Array.isArray(info)) {
        return json({ message: "Dados do veículo não encontrados." }, 404);
      }
      const vehicleInfo = Object.fromEntries(vehicleFields.flatMap((key) => {
        const value = info[key];
        return (typeof value === "string" && value.length <= 100) ||
            (typeof value === "number" && Number.isFinite(value))
          ? [[key, value]]
          : [];
      }));
      return json({ vehicle_info: vehicleInfo }, 200);
    } catch {
      // Log only a fixed event, without provider data, plates, tokens or request headers.
      console.error("vehicle_lookup_upstream_error");
      return json({ message: "Serviço de consulta indisponível." }, 502);
    }
  };
}
