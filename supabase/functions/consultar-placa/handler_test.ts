import { createPlateHandler } from "./handler.ts";

const origin = "https://ironclad.example.invalid";
const handler = createPlateHandler({
  firebaseConfigured: true,
  allowedOrigins: new Set([origin]),
  isEmployee: (token) =>
    Promise.resolve(token === "employee" ? "test-employee" : false),
  reserve: () => Promise.resolve(true),
  lookup: (plate) => {
    if (plate !== "ABC1D23") throw new Error("Placa não normalizada.");
    return Promise.resolve(Response.json({
      vehicle_info: { marca: "Marca", owner: "fixture", year: 2026 },
      irrelevant: "fixture",
    }));
  },
});

function assertEqual(actual: unknown, expected: unknown) {
  if (actual !== expected) {
    throw new Error(`Esperado ${expected}, recebido ${actual}`);
  }
}

Deno.test("CORS aceita somente a origem configurada", async () => {
  const allowed = await handler(
    new Request(origin, {
      method: "OPTIONS",
      headers: { Origin: origin },
    }),
  );
  assertEqual(allowed.status, 204);
  assertEqual(allowed.headers.get("Access-Control-Allow-Origin"), origin);
  const denied = await handler(
    new Request(origin, {
      method: "OPTIONS",
      headers: { Origin: "https://other.example.invalid" },
    }),
  );
  assertEqual(denied.status, 403);
  assertEqual(denied.headers.get("Access-Control-Allow-Origin"), null);
});

Deno.test("requer funcionário e valida o corpo", async () => {
  for (
    const [token, status] of [["", 401], ["other", 403], [
      "employee",
      422,
    ]] as const
  ) {
    const response = await handler(
      new Request(origin, {
        method: "POST",
        headers: token ? { Authorization: `Bearer ${token}` } : {},
        body: JSON.stringify({ plate: "inválida" }),
      }),
    );
    assertEqual(response.status, status);
  }
});

Deno.test("normaliza placa e retorna somente campos usados pelo app", async () => {
  const response = await handler(
    new Request(origin, {
      method: "POST",
      headers: { Authorization: "Bearer employee" },
      body: JSON.stringify({ plate: "abc-1d23" }),
    }),
  );
  assertEqual(response.status, 200);
  assertEqual(response.headers.get("Cache-Control"), "no-store");
  const data = await response.json();
  assertEqual(data.vehicle_info.marca, "Marca");
  assertEqual(data.vehicle_info.year, 2026);
  assertEqual(data.vehicle_info.owner, undefined);
  assertEqual(data.irrelevant, undefined);
});

Deno.test("não chama o fornecedor com quota esgotada ou indisponível", async () => {
  for (
    const [reserve, expected] of [
      [async () => false, 429],
      [async () => {
        throw new Error("quota indisponível");
      }, 503],
      [null, 503],
    ] as const
  ) {
    let calls = 0;
    const guarded = createPlateHandler({
      firebaseConfigured: true,
      allowedOrigins: new Set([origin]),
      isEmployee: async () => "employee-test",
      reserve,
      lookup: async () => {
        calls++;
        return Response.json({});
      },
    });
    const response = await guarded(
      new Request(origin, {
        method: "POST",
        headers: { Authorization: "Bearer employee" },
        body: JSON.stringify({ plate: "ABC1D23" }),
      }),
    );
    assertEqual(response.status, expected);
    assertEqual(calls, 0);
  }
});
