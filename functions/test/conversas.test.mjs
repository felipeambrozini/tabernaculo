import assert from "node:assert/strict";
import {test} from "node:test";
import {
  conversaSemLimite,
  decisaoDaCota,
  eventoDaGemini,
  limparChaveGemini,
  validarPedidoDeConversa,
} from "../lib/conversas.js";

const pedidoValido = {
  persona: "spurgeon",
  systemInstruction: {parts: [{text: "Você é Charles Spurgeon."}]},
  contents: [
    {role: "user", parts: [{text: "Estou ansioso."}]},
    {role: "model", parts: [{text: "Busque o Senhor."}]},
    {role: "user", parts: [{text: "Como?"}]},
  ],
};

test("validarPedidoDeConversa aceita o contrato e fixa o teto da persona", () => {
  const pedido = validarPedidoDeConversa(pedidoValido);
  assert.equal(pedido.persona, "spurgeon");
  assert.equal(pedido.maxTokensDeResposta, 2048);
  assert.equal(pedido.conteudos.length, 3);
  const doFelipe = validarPedidoDeConversa({
    ...pedidoValido,
    persona: "felipe",
  });
  assert.equal(doFelipe.maxTokensDeResposta, 16384);
});

test("validarPedidoDeConversa recusa persona fora da lista e teto do cliente", () => {
  assert.equal(
      validarPedidoDeConversa({...pedidoValido, persona: "outra"}), null);
  // generationConfig do cliente é ignorado: o teto é o do servidor.
  const pedido = validarPedidoDeConversa({
    ...pedidoValido,
    generationConfig: {maxOutputTokens: 999999},
  });
  assert.equal(pedido.maxTokensDeResposta, 2048);
});

test("validarPedidoDeConversa recusa conversa fora do formato da Gemini", () => {
  const casos = [
    null,
    {},
    {...pedidoValido, contents: []},
    // Começando na persona, papéis repetidos e terminando na persona.
    {...pedidoValido, contents: [
      {role: "model", parts: [{text: "Oi"}]},
      {role: "user", parts: [{text: "Oi"}]},
    ]},
    {...pedidoValido, contents: [
      {role: "user", parts: [{text: "Oi"}]},
      {role: "user", parts: [{text: "Oi de novo"}]},
    ]},
    {...pedidoValido, contents: [
      {role: "user", parts: [{text: "Oi"}]},
      {role: "model", parts: [{text: "Oi"}]},
    ]},
    // Pergunta acima do teto dobrado da persona.
    {...pedidoValido, contents: [
      {role: "user", parts: [{text: "a".repeat(4003)}]},
    ]},
    // Instrução de sistema gigante.
    {...pedidoValido, systemInstruction: {parts: [{text: "a".repeat(120001)}]}},
  ];
  for (const caso of casos) {
    assert.equal(validarPedidoDeConversa(caso), null);
  }
});

test("conversaSemLimite é o dono no Google e o convidado, verificados", () => {
  const base = {
    emailVerificado: true,
    provedor: "google.com",
    convidado: false,
    emailDoDono: "felipe.anegrini@gmail.com",
  };
  assert.equal(conversaSemLimite({
    ...base, email: "Felipe.ANegrini@gmail.com",
  }), true);
  // Mesmo e-mail por outro provedor não é o dono.
  assert.equal(conversaSemLimite({
    ...base, email: "felipe.anegrini@gmail.com", provedor: "apple.com",
  }), false);
  assert.equal(conversaSemLimite({
    ...base, email: "convidada@exemplo.com", provedor: "apple.com",
    convidado: true,
  }), true);
  // Sem e-mail verificado ninguém conversa sem limite.
  assert.equal(conversaSemLimite({
    ...base, email: "convidada@exemplo.com", convidado: true,
    emailVerificado: false,
  }), false);
  assert.equal(conversaSemLimite({...base, email: "outra@exemplo.com"}),
      false);
});

test("decisaoDaCota: usada não volta, reserva recente segura, velha libera", () => {
  const validade = 10 * 60 * 1000;
  assert.equal(
      decisaoDaCota(["spurgeon"], "spurgeon", undefined, 1000, validade),
      "usada");
  assert.equal(
      decisaoDaCota([], "spurgeon", 1000, 2000, validade), "ocupada");
  assert.equal(
      decisaoDaCota([], "spurgeon", 1000, 1000 + validade, validade),
      "livre");
  assert.equal(
      decisaoDaCota(["felipe"], "spurgeon", undefined, 1000, validade),
      "livre");
});

test("eventoDaGemini distingue texto, pensamento e bloqueio", () => {
  assert.deepEqual(eventoDaGemini({
    candidates: [{content: {parts: [{text: "Amém."}]}}],
  }), {texto: true, bloqueio: false});
  assert.deepEqual(eventoDaGemini({
    candidates: [{content: {parts: [{text: "pensando", thought: true}]}}],
  }), {texto: false, bloqueio: false});
  assert.deepEqual(eventoDaGemini({
    promptFeedback: {blockReason: "SAFETY"},
  }), {texto: false, bloqueio: true});
  assert.deepEqual(eventoDaGemini({
    candidates: [{finishReason: "MAX_TOKENS",
      content: {parts: [{text: "pela metade"}]}}],
  }), {texto: true, bloqueio: false});
  assert.deepEqual(eventoDaGemini(null), {texto: false, bloqueio: false});
});

test("validarPedidoDeConversa diz o motivo da recusa e aceita fala longa", () => {
  const motivos = [];
  assert.equal(
      validarPedidoDeConversa(
          {...pedidoValido, persona: "outra"}, (m) => motivos.push(m)),
      null);
  assert.deepEqual(motivos, ["persona fora da lista"]);
  // Resposta do Felipe no teto de tokens, guardada e voltando no histórico.
  const pedido = validarPedidoDeConversa({
    ...pedidoValido,
    persona: "felipe",
    contents: [
      {role: "user", parts: [{text: "Faça o sermão."}]},
      {role: "model", parts: [{text: "a".repeat(80000)}]},
      {role: "user", parts: [{text: "E os cortes?"}]},
    ],
  });
  assert.equal(pedido.conteudos.length, 3);
});

test("limparChaveGemini tira espaço, quebra e aspas da colagem", () => {
  assert.equal(limparChaveGemini("  AIzaExemplo\n"), "AIzaExemplo");
  assert.equal(limparChaveGemini("\"AIzaExemplo\""), "AIzaExemplo");
  assert.equal(limparChaveGemini("' AIza Exemplo '"), "AIzaExemplo");
  assert.equal(limparChaveGemini("AIzaExemplo"), "AIzaExemplo");
});

test("histórico longo cai pelo começo em vez de recusar a conversa", () => {
  const falas = [];
  for (let i = 0; i < 8; i++) {
    falas.push({role: "user", parts: [{text: "pergunta " + i}]});
    falas.push({role: "model", parts: [{text: "a".repeat(90000)}]});
  }
  falas.push({role: "user", parts: [{text: "E agora?"}]});
  const pedido = validarPedidoDeConversa({
    ...pedidoValido, persona: "felipe", contents: falas,
  });
  assert.notEqual(pedido, null);
  assert.equal(pedido.conteudos[0].role, "user");
  assert.equal(
      pedido.conteudos[pedido.conteudos.length - 1].parts[0].text,
      "E agora?");
  assert.ok(pedido.conteudos.length < falas.length);
});
