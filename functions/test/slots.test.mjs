import assert from "node:assert/strict";
import {readFileSync} from "node:fs";
import {test} from "node:test";
import {SLOTS} from "../lib/slots.js";

const conteudo = JSON.parse(readFileSync(
    new URL("../src/assets/conteudo-lembretes.json", import.meta.url), "utf8"));

const slot = (chave) => SLOTS.find((s) => s.chave === chave);

test("cadastro sem os horários de O Intérprete não recebe o slot dele", () => {
  const antigo = {minutosManha: 360, minutosNoite: 1080, fuso: "Etc/UTC"};
  assert.equal(slot("interprete_manha").minutos(antigo), undefined);
  assert.equal(slot("interprete_noite").minutos(antigo), undefined);
  // Os dois slots mais velhos continuam herdando a manhã.
  assert.equal(slot("promessas").minutos(antigo), 360);
  assert.equal(slot("leitura").minutos(antigo), 360);
});

test("O Intérprete usa os próprios horários, meia-noite inclusive", () => {
  const novo = {
    minutosManha: 360, minutosNoite: 1080, fuso: "Etc/UTC",
    minutosInterpreteManha: 0, minutosInterpreteNoite: 1200,
  };
  assert.equal(slot("interprete_manha").minutos(novo), 0);
  assert.equal(slot("interprete_noite").minutos(novo), 1200);
});

test("O Intérprete para com o período desligado no painel", () => {
  assert.deepEqual(slot("interprete_manha").interruptores,
      ["interpreteAtivo", "manhaAtivo"]);
  assert.deepEqual(slot("interprete_noite").interruptores,
      ["interpreteAtivo", "noiteAtivo"]);
});

test("todo dia do ano tem texto para os seis slots", () => {
  assert.equal(SLOTS.length, 6);
  assert.equal(Object.keys(conteudo).length, 366);
  for (const [dia, c] of Object.entries(conteudo)) {
    // 2028 é bissexto: só nele existe a leitura do cronograma em 29/02.
    for (const s of SLOTS) assert.ok(s.corpo(c, 2028), `${dia} ${s.chave}`);
  }
  assert.equal(slot("interprete_manha").corpo(conteudo["01-01"], 2027),
      "Venha ler os comentários de Spurgeon para sua manhã em " +
      "Gênesis 1:1-5; João 1:1-14");
});

test("chaves e campos de envio não se repetem", () => {
  assert.equal(new Set(SLOTS.map((s) => s.chave)).size, SLOTS.length);
  assert.equal(new Set(SLOTS.map((s) => s.campoUltimoEnvio)).size, SLOTS.length);
});

test("a leitura anunciada é a do plano anual escolhido", () => {
  const leitura = slot("leitura");
  const dia1 = conteudo["01-01"];
  assert.equal(leitura.corpo(dia1, 2027, {}), "Marcos 1 a 3");
  assert.equal(
      leitura.corpo(dia1, 2027, {planoAnual: "tabernaculo"}), "Marcos 1 a 3");
  assert.equal(
      leitura.corpo(dia1, 2027, {planoAnual: "cronologico"}), "Gênesis 1 a 3");
  assert.equal(
      leitura.corpo(dia1, 2027, {planoAnual: "genesis_apocalipse"}),
      "Gênesis 1 a 3");
  // 29/02 só existe na versão bissexta de cada plano.
  const bissexto = conteudo["29-02"];
  assert.equal(
      leitura.corpo(bissexto, 2028, {planoAnual: "cronologico"}),
      "Números 14 e 15");
  assert.equal(
      leitura.corpo(bissexto, 2028, {planoAnual: "genesis_apocalipse"}),
      "Deuteronômio 3 e 4");
  // Todo dia tem leitura nos três planos, nos dois anos.
  for (const [dia, c] of Object.entries(conteudo)) {
    for (const planoAnual of ["tabernaculo", "cronologico", "genesis_apocalipse"]) {
      assert.ok(leitura.corpo(c, 2028, {planoAnual}), `${dia} ${planoAnual}`);
      if (dia !== "29-02") {
        assert.ok(leitura.corpo(c, 2027, {planoAnual}), `${dia} ${planoAnual}`);
      }
    }
  }
});
