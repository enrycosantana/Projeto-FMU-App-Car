import { randomBytes } from "node:crypto";
import { mkdir, readFile, writeFile } from "node:fs/promises";
import { deleteApp, initializeApp } from "firebase/app";
import {
  connectAuthEmulator, createUserWithEmailAndPassword, getAuth,
  signInWithEmailAndPassword, signOut,
} from "firebase/auth";
import {
  connectFirestoreEmulator, doc, getFirestore, runTransaction, serverTimestamp,
  Timestamp,
} from "firebase/firestore";

const projectId = "demo-ironclad";
const host = "127.0.0.1";
const authPort = 9099;
const firestorePort = 8080;
const authOrigin = `http://${host}:${authPort}`;
const directory = new URL("../../.ironclad-demo/", import.meta.url);
const accountFile = new URL("conta.json", directory);

function requireLocalEnvironment() {
  for (const [variable, expected] of [
    ["GCLOUD_PROJECT", projectId],
    ["GOOGLE_CLOUD_PROJECT", projectId],
    ["FIREBASE_PROJECT", projectId],
    ["FIREBASE_AUTH_EMULATOR_HOST", `${host}:${authPort}`],
    ["FIRESTORE_EMULATOR_HOST", `${host}:${firestorePort}`],
  ]) {
    if (process.env[variable] !== undefined && process.env[variable] !== expected) {
      throw new Error(`${variable} deve apontar para demo-ironclad em loopback.`);
    }
  }
  if (process.argv.length !== 2) {
    throw new Error("O seed fixa o projeto demo-ironclad e não aceita argumentos.");
  }
}

async function localAccount() {
  await mkdir(directory, { recursive: true, mode: 0o700 });
  const generated = {
    email: `demo-${randomBytes(6).toString("hex")}@ironclad.example.invalid`,
    password: randomBytes(24).toString("base64url"),
  };
  try {
    await writeFile(accountFile, JSON.stringify(generated, null, 2) + "\n", {
      flag: "wx", mode: 0o600,
    });
  } catch (error) {
    if (error.code !== "EEXIST") throw error;
  }
  const account = JSON.parse(await readFile(accountFile, "utf8"));
  if (!/^demo-[a-f0-9]{12}@ironclad\.example\.invalid$/.test(account.email) ||
      typeof account.password !== "string" || account.password.length < 16) {
    throw new Error("Arquivo de conta inválido para a demonstração local.");
  }
  return account;
}

async function signInEmployee(auth, account) {
  let signedIn;
  try {
    signedIn = await signInWithEmailAndPassword(auth, account.email, account.password);
  } catch (error) {
    if (!["auth/user-not-found", "auth/invalid-credential", "auth/invalid-login-credentials"].includes(error.code)) {
      throw error;
    }
    signedIn = await createUserWithEmailAndPassword(auth, account.email, account.password);
  }
  if ((await signedIn.user.getIdTokenResult()).claims.employee === true) return;

  const provision = await fetch(
    `${authOrigin}/identitytoolkit.googleapis.com/v1/projects/${projectId}/accounts:update`,
    {
      method: "POST",
      redirect: "error",
      headers: { Authorization: "Bearer owner", "Content-Type": "application/json" },
      body: JSON.stringify({
        localId: signedIn.user.uid,
        customAttributes: JSON.stringify({ employee: true }),
      }),
    },
  );
  if (!provision.ok) throw new Error(`Falha ao provisionar no Auth Emulator (HTTP ${provision.status}).`);
  await signOut(auth);
  signedIn = await signInWithEmailAndPassword(auth, account.email, account.password);
  if ((await signedIn.user.getIdTokenResult()).claims.employee !== true) {
    throw new Error("A conta local não recebeu a autorização de funcionário.");
  }
}

async function seed(db) {
  let added = 0;
  async function ensure(collection, id, fields) {
    const ref = doc(db, collection, `demo-${id}`);
    const created = await runTransaction(db, async (transaction) => {
      if ((await transaction.get(ref)).exists()) return false;
      transaction.set(ref, fields);
      return true;
    });
    if (created) added++;
    return created ? ref : null;
  }

  async function changeStatus(ref, before, after) {
    if (!ref) return;
    await runTransaction(db, async (transaction) => {
      const current = await transaction.get(ref);
      if (current.data()?.status === before) {
        transaction.update(ref, { status: after, updatedAt: serverTimestamp() });
      }
    });
  }

  const customer = (name, phone) => ({
    name, phone, email: null, createdAt: serverTimestamp(), updatedAt: null,
  });
  const vehicle = (clientId, brand, model, plate) => ({
    clientId, brand, model, plate, year: 2025, color: "Preto", fuelType: "Flex",
    chassis: null, createdAt: serverTimestamp(), updatedAt: null,
  });
  await ensure("clients", "client-a", customer("Cliente Alfa (Demo)", "11000000000"));
  await ensure("clients", "client-b", customer("Cliente Beta (Demo)", "11000000001"));
  await ensure("vehicles", "vehicle-a", vehicle("demo-client-a", "Marca Alfa", "Modelo A", "DEM0A01"));
  await ensure("vehicles", "vehicle-b", vehicle("demo-client-b", "Marca Beta", "Modelo B", "DEM0B02"));

  const linkA = { clientId: "demo-client-a", vehicleId: "demo-vehicle-a" };
  const linkB = { clientId: "demo-client-b", vehicleId: "demo-vehicle-b" };
  const order = await ensure("service_orders", "order-a", {
    ...linkA, description: "Revisão preventiva (Demo)", mechanic: "Equipe Demo",
    status: "Aberta", diagnosis: "", servicesPerformed: "",
    createdAt: serverTimestamp(), updatedAt: null,
  });
  await changeStatus(order, "Aberta", "Em andamento");

  const items = [
    { type: "service", description: "Inspeção preventiva (Demo)", quantity: 1, unitPriceCents: 9000 },
    { type: "part", description: "Filtro (Demo)", quantity: 2, unitPriceCents: 3500 },
  ];
  const budget = (link) => ({
    ...link, status: "draft", items, totalCents: 16000,
    createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
  });
  const pending = await ensure("budgets", "budget-a", budget(linkA));
  await changeStatus(pending, "draft", "pending");
  const approved = await ensure("budgets", "budget-b", budget(linkB));
  await changeStatus(approved, "draft", "pending");
  await changeStatus(approved, "pending", "approved");

  const now = new Date();
  for (const [id, link, day, title] of [
    ["appointment-a", linkA, now.getDate(), "Inspeção de hoje (Demo)"],
    ["appointment-b", linkB, now.getDate() + 1, "Revisão de amanhã (Demo)"],
  ]) {
    const start = new Date(now.getFullYear(), now.getMonth(), day, 10);
    const end = new Date(now.getFullYear(), now.getMonth(), day, 11);
    await ensure("appointments", id, {
      ...link, status: "scheduled", description: title,
      startsAt: Timestamp.fromDate(start), endsAt: Timestamp.fromDate(end),
      createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
    });
  }
  return added;
}

async function main() {
  requireLocalEnvironment();
  const app = initializeApp({ projectId, apiKey: "demo-api-key" });
  try {
    const auth = getAuth(app);
    connectAuthEmulator(auth, authOrigin, { disableWarnings: true });
    const db = getFirestore(app);
    connectFirestoreEmulator(db, host, firestorePort);
    await signInEmployee(auth, await localAccount());
    const added = await seed(db);
    console.log(`Demo local pronta. Registros criados: ${added}. Conta em .ironclad-demo/conta.json.`);
  } finally {
    await deleteApp(app);
  }
}

main().catch((error) => {
  console.error(`Seed interrompido: ${error?.code ?? error.message}`);
  process.exitCode = 1;
});
