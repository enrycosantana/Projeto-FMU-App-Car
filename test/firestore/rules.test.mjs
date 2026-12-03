import assert from "node:assert/strict";
import { before, beforeEach, after, test } from "node:test";
import { readFileSync } from "node:fs";
import {
  initializeTestEnvironment, assertFails, assertSucceeds,
} from "@firebase/rules-unit-testing";
import {
  collection, deleteDoc, doc, getCountFromServer, getDoc, getDocs, limit,
  orderBy, query, runTransaction, serverTimestamp, setDoc, Timestamp,
  updateDoc, where, writeBatch,
} from "firebase/firestore";

import { initializeApp, deleteApp } from "firebase/app";
import {
  connectAuthEmulator, createUserWithEmailAndPassword, getAuth,
  signInWithEmailAndPassword, signOut,
} from "firebase/auth";
import { connectFirestoreEmulator, getFirestore } from "firebase/firestore";

const projectId = "demo-ironclad";
let env;
const employee = () => env.authenticatedContext("employee", { employee: true }).firestore();
const client = () => ({
  name: "Cliente sintético", phone: "(11) 99999-9999", email: null,
  createdAt: serverTimestamp(), updatedAt: null,
});
const vehicle = (clientId = "client") => ({
  clientId, brand: "Marca", model: "Modelo", year: 2025, plate: "ABC1D23",
  color: "Preto", fuelType: "Flex", chassis: null,
  createdAt: serverTimestamp(), updatedAt: null,
});
const appointment = () => ({
  clientId: "client", vehicleId: "vehicle", description: "Teste local",
  status: "scheduled", startsAt: Timestamp.fromMillis(10000),
  endsAt: Timestamp.fromMillis(20000), createdAt: serverTimestamp(),
  updatedAt: serverTimestamp(),
});
const item = { type: "service", description: "Serviço sintético", quantity: 2, unitPriceCents: 500 };
const draft = () => ({
  clientId: "client", vehicleId: "vehicle", status: "draft",
  items: [item], totalCents: 1000, createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
});
const order = (budgetId) => ({
  clientId: "client", vehicleId: "vehicle", description: "Serviço sintético",
  mechanic: "Funcionário sintético", status: "Aberta", diagnosis: "",
  servicesPerformed: "", createdAt: serverTimestamp(), updatedAt: null,
  ...(budgetId ? { budgetId } : {}),
});
const status = (value) => ({ status: value, updatedAt: serverTimestamp() });

async function approve(db, id) {
  const ref = doc(db, "budgets", id);
  await setDoc(ref, draft());
  await updateDoc(ref, status("pending"));
  await updateDoc(ref, status("approved"));
}

before(async () => {
  if (process.env.FIRESTORE_EMULATOR_HOST !== "127.0.0.1:8080" ||
      process.env.GCLOUD_PROJECT !== projectId) {
    throw new Error("Execute via emulators:exec com o projeto demo-ironclad.");
  }
  env = await initializeTestEnvironment({
    projectId,
    firestore: {
      host: "127.0.0.1", port: 8080,
      rules: readFileSync(new URL("../../firestore.rules", import.meta.url), "utf8"),
    },
  });
});
beforeEach(async () => {
  await env.clearFirestore();
  const db = employee();
  await setDoc(doc(db, "clients", "client"), client());
  await setDoc(doc(db, "clients", "other"), client());
  await setDoc(doc(db, "vehicles", "vehicle"), vehicle());
  await setDoc(doc(db, "vehicles", "other"), vehicle("other"));
});
after(async () => { await env?.cleanup(); });

test("nega leituras e escritas sem claim e nega coleções desconhecidas", async () => {
  const unauth = env.unauthenticatedContext().firestore();
  const noClaim = env.authenticatedContext("other").firestore();
  const wrongType = env.authenticatedContext("wrong", { employee: "true" }).firestore();
  for (const db of [unauth, noClaim, wrongType]) {
    await assertFails(getDoc(doc(db, "clients", "client")));
    await assertFails(getDocs(collection(db, "clients")));
    await assertFails(setDoc(doc(db, "clients", "invalid"), client()));
  }
  const db = employee();
  await assertSucceeds(getDoc(doc(db, "clients", "client")));
  await assertFails(setDoc(doc(db, "unknown", "invalid"), { flag: true }));
});

test("valida campos e impede remoção de entidades e troca de proprietário", async () => {
  const db = employee();
  await assertFails(setDoc(doc(db, "clients", "invalid"), { ...client(), phone: "123" }));
  await assertFails(setDoc(doc(db, "clients", "invalid"), { ...client(), cpf: "synthetic" }));
  await assertFails(setDoc(doc(db, "vehicles", "invalid"), vehicle("missing")));
  await assertFails(updateDoc(doc(db, "vehicles", "vehicle"), {
    clientId: "other", updatedAt: serverTimestamp(),
  }));
  await assertFails(deleteDoc(doc(db, "clients", "client")));
  await assertFails(deleteDoc(doc(db, "vehicles", "vehicle")));
  await assertSucceeds(updateDoc(doc(db, "vehicles", "vehicle"), {
    color: "Azul", updatedAt: serverTimestamp(),
  }));
});

test("valida vínculo, status, timestamps e preserva agenda encerrada", async () => {
  const db = employee();
  const ref = doc(db, "appointments", "one");
  await assertFails(setDoc(ref, { ...appointment(), vehicleId: "other" }));
  await assertFails(setDoc(ref, { ...appointment(), endsAt: Timestamp.fromMillis(10000) }));
  await assertFails(setDoc(ref, { ...appointment(), status: "completed" }));
  await assertSucceeds(setDoc(ref, appointment()));
  await assertFails(updateDoc(ref, status("completed")));
  await assertSucceeds(updateDoc(ref, { ...status("cancelled"), closedAt: serverTimestamp() }));
  await assertFails(updateDoc(ref, { description: "Editado", updatedAt: serverTimestamp() }));
  await assertFails(deleteDoc(ref));
  await assertFails(setDoc(doc(db, "service_orders", "invalid"), { ...order(), vehicleId: "other" }));
  const validOrder = doc(db, "service_orders", "standalone");
  await assertSucceeds(setDoc(validOrder, order()));
  await assertSucceeds(updateDoc(validOrder, status("Concluída")));
  await assertSucceeds(deleteDoc(validOrder));
});

test("valida itens, soma inteira, transições e orçamento no limite", async () => {
  const db = employee();
  const ref = doc(db, "budgets", "draft");
  await assertFails(setDoc(ref, { ...draft(), totalCents: 1 }));
  await assertFails(setDoc(ref, { ...draft(), items: [{ ...item, quantity: 0 }], totalCents: 0 }));
  await assertFails(setDoc(ref, { ...draft(), items: [{ ...item, unitPriceCents: -1 }], totalCents: 0 }));
  await assertSucceeds(setDoc(ref, {
    ...draft(), items: Array(8).fill(item), totalCents: 8000,
  }));
  await assertFails(updateDoc(ref, {
    items: Array(9).fill(item), totalCents: 9000, updatedAt: serverTimestamp(),
  }));
  await assertFails(updateDoc(ref, status("approved")));
  await assertSucceeds(updateDoc(ref, status("pending"))).catch(error => { throw new Error("Envio no limite: " + error.message); });
  await assertFails(updateDoc(ref, { totalCents: 999, updatedAt: serverTimestamp() }));
  await assertSucceeds(updateDoc(ref, status("rejected")));
  await assertFails(updateDoc(ref, status("approved")));
});

test("exige conversão cruzada atômica e preserva o vínculo", async () => {
  const db = employee();
  await approve(db, "budget");
  const budget = doc(db, "budgets", "budget");
  const os = doc(db, "service_orders", "generated");
  const conversion = { serviceOrderId: os.id, convertedAt: serverTimestamp(), updatedAt: serverTimestamp() };
  await assertFails(setDoc(os, order(budget.id)));
  await assertFails(updateDoc(budget, conversion));

  const batch = writeBatch(db);
  batch.set(os, order(budget.id));
  batch.update(budget, conversion);
  await assertSucceeds(batch.commit());
  await assertFails(deleteDoc(os));
  await assertFails(updateDoc(os, { clientId: "other", vehicleId: "other", updatedAt: serverTimestamp() }));
  await assertSucceeds(updateDoc(os, status("Em andamento")));
  await assertFails(updateDoc(budget, { serviceOrderId: "another", updatedAt: serverTimestamp() }));
});

test("duas transações concorrentes convergem no mesmo ID e as consultas do dashboard funcionam", async () => {
  const first = employee();
  const second = env.authenticatedContext("employee-2", { employee: true }).firestore();
  await approve(first, "concurrent");
  await setDoc(doc(first, "appointments", "upcoming"), appointment());

  const convert = (db, id) => runTransaction(db, async (tx) => {
    const budgetRef = doc(db, "budgets", "concurrent");
    const existing = (await tx.get(budgetRef)).data().serviceOrderId;
    if (existing) return existing;
    const os = doc(db, "service_orders", id);
    tx.set(os, order(budgetRef.id));
    tx.update(budgetRef, {
      serviceOrderId: id, convertedAt: serverTimestamp(), updatedAt: serverTimestamp(),
    });
    return id;
  });
  const attempts = await Promise.allSettled([convert(first, "first"), convert(second, "second")]);
  const completed = attempts.filter((attempt) => attempt.status === "fulfilled");
  assert.ok(completed.length > 0);
  for (const attempt of attempts.filter((attempt) => attempt.status === "rejected")) {
    assert.ok(["permission-denied", "aborted"].includes(attempt.reason.code));
  }
  assert.equal(await convert(second, "retry"), completed[0].value);
  assert.equal((await getCountFromServer(query(collection(first, "service_orders"),
    where("status", "in", ["Aberta", "Em andamento", "Aguardando peças"])))).data().count, 1);
  assert.equal((await getDocs(query(collection(first, "service_orders"), orderBy("createdAt", "desc"), limit(5)))).size, 1);
  assert.equal((await getCountFromServer(query(collection(first, "appointments"),
    where("status", "==", "scheduled"), where("startsAt", ">=", Timestamp.fromMillis(0)),
    where("startsAt", "<", Timestamp.fromMillis(30000))))).data().count, 1);
  assert.equal((await getDocs(query(collection(first, "appointments"),
    where("status", "==", "scheduled"), where("startsAt", ">=", Timestamp.fromMillis(0)),
    orderBy("startsAt"), limit(5)))).size, 1);
});

test("Auth Emulator integra login, provisionamento de claim e regras", async () => {
  if (process.env.FIREBASE_AUTH_EMULATOR_HOST !== "127.0.0.1:9099") {
    throw new Error("Auth Emulator local obrigatório.");
  }
  const app = initializeApp({ apiKey: "demo-api-key", projectId }, "auth-integration");
  try {
    const auth = getAuth(app);
    connectAuthEmulator(auth, "http://127.0.0.1:9099", { disableWarnings: true });
    const db = getFirestore(app);
    connectFirestoreEmulator(db, "127.0.0.1", 8080);
    const email = `local-${crypto.randomUUID()}@example.invalid`;
    const password = "test-only-emulator-password";
    const { user } = await createUserWithEmailAndPassword(auth, email, password);
    await assertFails(getDoc(doc(db, "clients", "client")));
    const response = await fetch(
      `http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/projects/${projectId}/accounts:update`,
      {
        method: "POST",
        headers: { Authorization: "Bearer owner", "Content-Type": "application/json" },
        body: JSON.stringify({ localId: user.uid, customAttributes: '{"employee":true}' }),
      },
    );
    assert.equal(response.ok, true, "Provisionamento deve usar exclusivamente o Auth Emulator");
    await signOut(auth);
    const signedIn = await signInWithEmailAndPassword(auth, email, password);
    assert.equal((await signedIn.user.getIdTokenResult()).claims.employee, true);
    await assertSucceeds(getDoc(doc(db, "clients", "client")));
  } finally {
    await deleteApp(app);
  }
});
