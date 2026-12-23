// Painel da fábrica — só lê /api/estado e desenha. Nenhuma ação altera a fábrica. Usa comum.js.

let estado = null, ultimoJson = "", feedVisto = new Set(), primeira = true;
let projetoSel = localStorage.getItem("painel.projeto");

const ETAPAS_ISSUE = [
  { k: "plan", nome: "Plan", ico: "🧭", quem: "planner" },
  { k: "build", nome: "Build", ico: "🛠️", quem: "builder" },
  { k: "gate", nome: "Gate", ico: "🧪", quem: "checks.sh" },
  { k: "review", nome: "Review", ico: "🔍", quem: "revisor" },
  { k: "pr", nome: "Aprovação", ico: "🙋", quem: "você" },
  { k: "merge", nome: "Merge", ico: "🚀", quem: "merge.sh" },
];
const ETAPAS_PRD = [
  { k: "revisor-prd", nome: "Revisor PRD", ico: "📋", quem: "revisor-prd" },
  { k: "decompor", nome: "Decompor", ico: "🧩", quem: "decompositor" },
  { k: "aguardando-aprovacao-lista", nome: "Aprovação", ico: "🙋", quem: "você" },
  { k: "criar", nome: "Issues", ico: "📌", quem: "criar-issues.sh" },
];


// ---------------------------------------------------------------- ciclo
async function atualizar() {
  try {
    const r = await fetch("/api/estado", { cache: "no-store" });
    const txt = await r.text();
    $("#aovivo").className = "aovivo ok";
    if (txt === ultimoJson) return;
    ultimoJson = txt;
    estado = JSON.parse(txt);
    desenhar();
  } catch {
    $("#aovivo").className = "aovivo erro";
    $("#aovivo span").textContent = "painel offline";
  }
}
setInterval(atualizar, 2000);
setInterval(tique, 1000);
atualizar();

function tique() {
  if (!estado) return;
  const seg = Math.round((Date.now() - data(estado.geradoEm)) / 1000);
  if ($("#aovivo").classList.contains("ok")) $("#aovivo span").textContent = "ao vivo · " + (seg < 3 ? "agora" : `há ${seg}s`);
  document.querySelectorAll("[data-desde]").forEach((el) => (el.textContent = duracao(Date.now() - data(el.dataset.desde))));
}


// ---------------------------------------------------------------- desenho
function desenhar() {
  const sel = $("#projeto");
  const nomes = estado.projetos.map((p) => p.nome);
  if (!nomes.includes(projetoSel)) projetoSel = nomes[0];
  sel.innerHTML = nomes.map((n) => `<option ${n === projetoSel ? "selected" : ""}>${esc(n)}</option>`).join("");
  sel.onchange = () => { projetoSel = sel.value; localStorage.setItem("painel.projeto", projetoSel); feedVisto.clear(); primeira = true; desenhar(); };

  const p = estado.projetos.find((x) => x.nome === projetoSel);
  if (!p) { $("main").innerHTML = `<div class="card vazio"><b>Nenhum projeto no portfólio</b>Rode <code>factory novo-projeto</code>.</div>`; return; }

  const jobAberto = (t) => p.jobs.filter((j) => j.tipo === t && j.status !== "finalizado").at(-1);
  const issueJob = jobAberto("issue"), prdJob = jobAberto("prd");
  const total = p.issues.length, feitas = p.issues.filter((i) => i.coluna === "concluida").length;

  desenharFases(p, prdJob, total, feitas);
  desenharAlerta(p);
  desenharProgresso(p, total, feitas);
  desenharLinha(p, issueJob || prdJob);
  desenharQuadro(p);
  desenharFeed(p);
  desenharHistorico(p);
  tique();
  primeira = false;
}

function desenharFases(p, prdJob, total, feitas) {
  let atual;
  if (p.status === "pronto-para-deploy") atual = 3;
  else if (prdJob || total === 0) atual = 0;
  else if (feitas < total) atual = 1;
  else atual = 2;
  const fases = [
    ["Entrada", "PRD → issues aprovadas"],
    ["Produção", total ? `${feitas}/${total} issues mergeadas` : "plan · build · gate · review"],
    ["Entrega", atual === 3 ? "pronto para deploy ✓" : "critérios de aceite conferidos"],
  ];
  $("#fases").innerHTML = fases.map(([t, s], i) => `
    <div class="fase ${i < atual ? "feita" : i === atual ? "atual" : ""}">
      <div class="num">${i < atual ? "✓" : "ABC"[i]}</div>
      <div><b>Fase ${"ABC"[i]} · ${t}</b><small>${esc(s)}</small></div>
    </div>`).join("");
}

function desenharAlerta(p) {
  const alertas = [];
  for (const j of p.jobs.filter((j) => j.status !== "finalizado")) {
    const nome = j.tipo === "issue" ? `issue #${j.ref}` : `PRD ${j.ref}`;
    if (j.status === "parado-limite")
      alertas.push(["vermelho", "⛔", `Limite de 3 rodadas na ${nome}`, "O builder não conseguiu passar no gate/revisão. A fábrica parou e espera sua decisão."]);
    else if (j.duvida)
      alertas.push(["", "❓", `Dúvida pendente na ${nome}`, "Um agente parou para perguntar em vez de chutar. Responda no chat da factory."]);
    else if (j.status === "aguardando-voce") {
      const e = chaveEtapa(j.etapa);
      const msg = e === "pr" ? ["Aprovar o merge", "PR aberto, review ok e gate verde. Responda <code>aprovado</code> no chat."]
        : e === "aguardando-aprovacao-lista" ? ["Aprovar a lista de issues", "O decompositor quebrou o PRD. Confira a lista no chat."]
        : ["Sua decisão", esc(j.etapa)];
      alertas.push(["", "🙋", `${msg[0]} · ${nome}`, msg[1]]);
    }
  }
  $("#alerta").innerHTML = alertas.map(([c, i, t, d]) => `
    <div class="alerta ${c}"><div class="ico">${i}</div><div><b>Esperando você: ${esc(t)}</b><p>${d}</p></div></div>`).join("");
}

function desenharProgresso(p, total, feitas) {
  const pct = total ? Math.round((feitas / total) * 100) : 0;
  $("#anelValor").style.strokeDashoffset = 326.7 * (1 - pct / 100);
  $("#pct").textContent = pct + "%";
  $("#pctSub").textContent = `${feitas} de ${total} issues`;
  const fin = p.jobs.filter((j) => j.tipo === "issue" && j.status === "finalizado");
  const media = fin.length ? Math.round(fin.reduce((a, j) => a + (j.duracaoMin || 0), 0) / fin.length) : null;
  const primeiraDe = fin.length ? Math.round((fin.filter((j) => j.rodadas === 0).length / fin.length) * 100) : null;
  const liberadas = p.issues.filter((i) => i.coluna === "liberada").length;
  const kpis = [
    [media != null ? `${media} min` : "—", "tempo médio / issue"],
    [primeiraDe != null ? `${primeiraDe}%` : "—", "aprovadas de primeira"],
    [fin.reduce((a, j) => a + j.rodadas, 0), "rodadas de correção"],
    [liberadas, "liberadas na fila"],
  ];
  $("#kpis").innerHTML = kpis.map(([v, l]) => `<div class="kpi"><b>${v}</b><span>${l}</span></div>`).join("");
}

// Entradas de cada etapa no histórico, com início e fim.
function linhaDoTempo(job) {
  const evs = job.historico.map((h) => ({ quando: h.quando, ev: h.evento }));
  const etapas = [];
  for (const e of evs) {
    if (e.ev.startsWith("etapa:")) {
      const nome = e.ev.slice(6).trim();
      if (etapas.length) etapas.at(-1).fim = e.quando;
      etapas.push({ k: chaveEtapa(nome), nome, inicio: e.quando });
    } else if (e.ev.startsWith("finalizado") && etapas.length) etapas.at(-1).fim = e.quando;
  }
  return etapas;
}

function desenharLinha(p, job) {
  const tag = $("#linhaTag");
  if (!job) {
    const prox = p.issues.find((i) => i.coluna === "liberada");
    tag.className = "tag"; tag.textContent = "parada";
    $("#linha").innerHTML = `<div class="vazio"><b>Linha de produção parada</b>${
      prox ? `Próxima liberada: <b style="display:inline">#${prox.numero}</b> ${esc(prox.titulo)}<br>Rode <code>factory run ${esc(p.nome)}</code> para produzir.`
           : p.issues.length && p.issues.every((i) => i.coluna === "concluida") ? `Todas as issues concluídas. Rode <code>factory entrega</code>.`
           : "Nenhuma issue liberada no momento."}</div>`;
    return;
  }
  const etapas = job.tipo === "issue" ? ETAPAS_ISSUE : ETAPAS_PRD;
  const tl = linhaDoTempo(job);
  const atualK = chaveEtapa(job.etapa);
  let idx = etapas.findIndex((e) => e.k === atualK);
  if (idx < 0) idx = 0;
  const esperando = job.status === "aguardando-voce" || job.duvida;
  const parado = job.status === "parado-limite";
  const ultima = tl.at(-1);

  tag.className = "tag " + (parado ? "parado" : esperando ? "aguardando" : "ativo");
  tag.textContent = parado ? "parado no limite" : esperando ? "esperando você" : "produzindo";

  const issue = p.issues.find((i) => String(i.numero) === String(job.ref));
  const titulo = job.tipo === "issue" ? `<span>#${job.ref}</span> ${esc(issue?.titulo || "")}` : `<span>PRD</span> ${esc(job.ref)}`;
  const gates = tl.filter((e) => e.k === "gate").length;
  const reviews = tl.filter((e) => e.k === "review").length;

  const nos = etapas.map((e, i) => {
    const vezes = tl.filter((x) => x.k === e.k);
    let cls = i < idx ? "feito" : i === idx ? (parado ? "falha" : esperando ? "espera" : "atual") : "";
    let det = "";
    if (i < idx && vezes.length) {
      const ms = vezes.reduce((a, v) => a + ((data(v.fim) || Date.now()) - data(v.inicio)), 0);
      det = duracao(ms) + (vezes.length > 1 ? ` · ${vezes.length}×` : "");
    } else if (i === idx && ultima) det = `<span data-desde="${ultima.inicio}"></span>`;
    else det = e.quem;
    return `<div class="no ${cls}"><div class="bola">${e.ico}</div><div class="nome">${e.nome}</div><div class="det">${det}</div></div>`;
  });
  const pipe = nos.map((n, i) => i === 0 ? n : `<div class="trilho ${i <= idx - 1 ? "feito" : i === idx && !esperando && !parado ? "ativo" : ""}"></div>${n}`).join("");

  const rod = Array.from({ length: estado.maxRodadas }, (_, i) => `<i class="${i < job.rodadas ? "usada" : ""}"></i>`).join("");
  $("#linha").innerHTML = `
    <div class="job-titulo">${titulo}</div>
    <div class="job-meta">
      <span>⏱ no job há <b data-desde="${job.criadoEm}"></b></span>
      ${job.tipo === "issue" ? `<span>🧪 gate ${gates}×</span><span>🔍 review ${reviews}×</span>` : ""}
      <span>rodadas <span class="rodadas">${rod}</span> ${job.rodadas}/${estado.maxRodadas}</span>
      ${issue ? `<span><i class="risco r-${esc(issue.risco)}"></i> risco ${esc(issue.risco)}</span>` : ""}
    </div>
    <div class="pipe">${pipe}</div>
    <div class="acoes-job">${job.arquivos.map((a) => `<button class="btn" data-abrir="${esc(job.id)}" data-arq="${esc(a)}">${esc(rotulo(a))}</button>`).join("")}</div>`;
}


function desenharQuadro(p) {
  const cols = [
    ["bloqueada", "Bloqueadas"], ["liberada", "Na fila"], ["producao", "Em produção"], ["aguardando", "Esperando você"], ["concluida", "Concluídas"],
  ];
  const parada = p.issues.filter((i) => i.coluna === "parada");
  $("#quadro").innerHTML = cols.map(([k, t]) => {
    let lista = p.issues.filter((i) => i.coluna === k || (k === "aguardando" && i.coluna === "parada"));
    if (k === "concluida") lista = lista.slice().reverse();
    return `<div class="coluna ${k}"><h4>${t}<span class="n">${lista.length}</span></h4>${lista.map(cartao).join("") || ""}</div>`;
  }).join("");
}

function cartao(i) {
  const deps = i.dependeDe.length
    ? "depende de " + i.dependeDe.map((d) => `<span class="${i.faltam.includes(d) ? "falta" : ""}">#${d}</span>`).join(", ")
    : "sem dependências";
  return `<div class="cartao" ${i.job ? `data-job="${esc(i.job)}"` : ""}>
    <div class="cab"><b>#${i.numero}</b><span><i class="risco r-${esc(i.risco)}" title="risco ${esc(i.risco)}"></i></span></div>
    <div class="t">${esc(i.titulo)}</div>
    <div class="deps">${deps}</div></div>`;
}

function desenharFeed(p) {
  const cls = (e) => /finalizado|GATE OK|mergead/i.test(e) ? "ev-ok" : /LIMITE/.test(e) ? "ev-err" : /rodada|aguardando/.test(e) ? "ev-warn" : "";
  $("#feed").innerHTML = p.atividade.map((a) => {
    const k = a.job + a.quando + a.evento, novo = !primeira && !feedVisto.has(k);
    feedVisto.add(k);
    return `<li class="${novo ? "novo" : ""}"><time>${hora(a.quando)}</time><span class="j">${esc(a.job)}</span><span class="${cls(a.evento)}">${esc(a.evento)}</span></li>`;
  }).join("") || `<li>Sem atividade ainda.</li>`;
}

function desenharHistorico(p) {
  const fin = p.jobs.filter((j) => j.tipo === "issue" && j.status === "finalizado").slice().reverse();
  $("#historico").innerHTML = fin.map((j) => {
    const issue = p.issues.find((i) => String(i.numero) === String(j.ref));
    const tl = linhaDoTempo(j);
    const tot = tl.reduce((a, e) => a + (data(e.fim) - data(e.inicio) || 0), 0) || 1;
    const seg = tl.map((e) => `<i class="c-${e.k === "pr" ? "pr" : esc(e.k)}" style="width:${((data(e.fim) - data(e.inicio) || 0) / tot) * 100}%" title="${esc(e.nome)}"></i>`).join("");
    return `<div class="hist" data-job="${esc(j.id)}"><span class="hn">#${esc(j.ref)}</span>
      <div><div class="ht">${esc(issue?.titulo || j.id)}</div><div class="barra">${seg}</div></div>
      <span class="hm">${j.duracaoMin ?? "?"} min<br>${j.rodadas} rodada${j.rodadas === 1 ? "" : "s"}</span></div>`;
  }).join("") || `<div class="vazio">Nenhuma issue concluída ainda.</div>`;
}

// ---------------------------------------------------------------- gaveta
document.addEventListener("click", (ev) => {
  const b = ev.target.closest("[data-abrir]");
  if (b) return abrirGaveta(b.dataset.abrir, b.dataset.arq);
  const c = ev.target.closest("[data-job]");
  if (c) return abrirGaveta(c.dataset.job);
});
$("#fechar").onclick = fecharGaveta;
$("#veu").onclick = fecharGaveta;
document.addEventListener("keydown", (e) => e.key === "Escape" && fecharGaveta());

function fecharGaveta() { $("#gaveta").classList.remove("aberta"); $("#veu").classList.remove("aberto"); }

function abrirGaveta(jobId, arq) {
  const p = estado.projetos.find((x) => x.nome === projetoSel);
  const job = p?.jobs.find((j) => j.id === jobId);
  if (!job) return;
  const issue = p.issues.find((i) => String(i.numero) === String(job.ref));
  $("#gavetaTitulo").textContent = job.tipo === "issue" ? `#${job.ref} · ${issue?.titulo || ""}` : `PRD ${job.ref}`;
  const ordem = ["spec.md", "review.md"];
  const arqs = job.arquivos.slice().sort((a, b) => (ordem.indexOf(a) + 1 || 99) - (ordem.indexOf(b) + 1 || 99));
  arq = arq || arqs[0];
  $("#gavetaAbas").innerHTML = arqs.map((a) => `<button class="aba ${a === arq ? "ativa" : ""}" data-a="${esc(a)}">${esc(rotulo(a))}</button>`).join("");
  $("#gavetaAbas").onclick = (e) => { const a = e.target.closest("[data-a]"); if (a) abrirGaveta(jobId, a.dataset.a); };
  $("#gaveta").classList.add("aberta"); $("#veu").classList.add("aberto");
  $("#gavetaCorpo").innerHTML = `<div class="vazio">carregando…</div>`;
  fetch(`/api/arquivo?projeto=${encodeURIComponent(p.nome)}&job=${encodeURIComponent(jobId)}&nome=${encodeURIComponent(arq)}`)
    .then((r) => (r.ok ? r.text() : Promise.reject()))
    .then((t) => ($("#gavetaCorpo").innerHTML = arq.endsWith(".md") ? `<div class="md">${markdown(t)}</div>` : `<div class="log">${esc(t)}</div>`))
    .catch(() => ($("#gavetaCorpo").innerHTML = `<div class="vazio">Não consegui ler ${esc(arq)}.</div>`));
}

