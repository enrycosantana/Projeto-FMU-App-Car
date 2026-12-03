export function makeReservation(
  read: (name: string) => string | undefined,
  request: typeof fetch = fetch,
): ((uid: string) => Promise<boolean>) | null {
  const limits = Object.fromEntries(
    ["GLOBAL_TOTAL", "EMPLOYEE_TOTAL", "GLOBAL_MINUTE", "EMPLOYEE_MINUTE"]
      .map((key) => {
        const value = read(`PLATE_QUOTA_${key}`) ?? "";
        return [
          key.toLowerCase(),
          /^[1-9]\d{0,6}$/.test(value) ? Number(value) : 0,
        ];
      }),
  );
  const url = read("SUPABASE_URL");
  const serviceKey = read("SUPABASE_SERVICE_ROLE_KEY");
  if (
    !url || !serviceKey ||
    Object.values(limits).some((n) => n < 1 || n > 1_000_000) ||
    limits.employee_total > limits.global_total ||
    limits.global_minute > limits.global_total ||
    limits.employee_minute >
      Math.min(limits.global_minute, limits.employee_total)
  ) {
    return null;
  }
  const endpoint = new URL("/rest/v1/rpc/reserve_ironclad_plate_lookup", url);

  return async (uid) => {
    const bytes = await crypto.subtle.digest(
      "SHA-256",
      new TextEncoder().encode(`ironclad-plate:${uid}`),
    );
    const employeeKey = Array.from(
      new Uint8Array(bytes),
      (byte) => byte.toString(16).padStart(2, "0"),
    ).join("");
    const response = await request(endpoint, {
      method: "POST",
      redirect: "error",
      signal: AbortSignal.timeout(5000),
      headers: {
        apikey: serviceKey,
        Authorization: `Bearer ${serviceKey}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({ employee_key: employeeKey, ...limits }),
    });
    if (!response.ok) throw new Error("Quota indisponível.");
    const decision = await response.json();
    if (typeof decision !== "boolean") {
      throw new Error("Resposta de quota inválida.");
    }
    return decision;
  };
}
