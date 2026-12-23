// Escritório da fábrica — cada agente é um funcionário na sua mesa. Só lê /api/estado.
const SALAS = [
  { id: "produto", nome: "Sala de Produto", ic: "📋", sub: "Fase A · PRD → issues" },
  { id: "engenharia", nome: "Engenharia", ic: "🛠️", sub: "Fase B · plan e build" },
  { id: "qualidade", nome: "Qualidade", ic: "🔬", sub: "Fase B · gate e review" },
  { id: "diretoria", nome: "Diretoria", ic: "🏛️", sub: "aprovações e merge" },
];

// chaves = etapas do job (job.sh etapa) que fazem este funcionário trabalhar
const EQUIPE = [
  { id: "revprd", sala: "produto", nome: "Ana", cargo: "Revisora de PRD", chaves: ["revisor-prd"], arq: ["parecer-prd.md"],
    visual: { pele: "#e0ac69", cabelo: "#1f1209", roupa: "#a855f7" }, oculos: true },
  { id: "decomp", sala: "produto", nome: "Davi", cargo: "Decompositor", chaves: ["decompor"], arq: ["historico.log"], tipoJob: "prd",
    visual: { pele: "#8d5524", cabelo: "#0b0705", roupa: "#ec4899" } },
  { id: "planner", sala: "engenharia", nome: "Paulo", cargo: "Planner", chaves: ["plan"], arq: ["spec.md"],
    visual: { pele: "#f1c27d", cabelo: "#7c4a1e", roupa: "#0ea5e9" }, oculos: true },
  { id: "builder", sala: "engenharia", nome: "Bia", cargo: "Builder", chaves: ["build"], arq: ["spec.md", "historico.log"],
    visual: { pele: "#c68642", cabelo: "#2d1b10", roupa: "#14b8a6" } },
  { id: "gate", sala: "qualidade", nome: "G4-T3", cargo: "Gate · checks.sh", chaves: ["gate"], arq: ["gate-*.log"], robo: true },
  { id: "revisor", sala: "qualidade", nome: "Rita", cargo: "Revisora de código", chaves: ["review"], arq: ["review.md"],
    visual: { pele: "#ffdbac", cabelo: "#b45309", roupa: "#6366f1" }, oculos: true },
  { id: "voce", sala: "diretoria", nome: "Você", cargo: "Dono da fábrica", chaves: ["pr", "aguardando-aprovacao-lista"], arq: ["pr-body.md", "review.md"],
    visual: { pele: "#d4a373", cabelo: "#111827", roupa: "#f59e0b" } },
  { id: "merge", sala: "diretoria", nome: "M3-RG", cargo: "Merge · merge.sh", chaves: ["merge"], arq: ["historico.log"], robo: true },
];
const FLUXO = { issue: ["plan", "build", "gate", "review", "pr", "merge"], prd: ["revisor-prd", "decompor", "aguardando-aprovacao-lista", "criar"] };

let estado = null, ultimoJson = "", projetoSel = localStorage.getItem("painel.projeto");
let salaAtual = Number(localStorage.getItem("escritorio.sala") || 0), salaDoTrabalho = null, montadoPara = null;

// ---------------------------------------------------------------- montagem (uma vez por projeto)
function montar() {
  $("#planta").innerHTML = SALAS.map((s, i) =>
    `<button class="comodo" data-sala="${i}"><span class="ic">${s.ic}</span><span><b>${s.nome}</b><small>${s.sub}</small></span><i class="luz"></i></button>`).join("");
  $("#trilha").innerHTML = SALAS.map((s) => `
    <section class="sala ${s.id}" id="sala-${s.id}">
      <div class="parede">
        <div class="placa-sala"><b>${s.ic} ${s.nome}</b><small>${s.sub}</small></div>
        <div class="lousa" style="left:calc(50% - 160px)" id="lousa-${s.id}"></div>
        <div class="janela" style="right:200px"><div class="nuvem"></div><div class="nuvem n2"></div>
          ${Array.from({ length: 9 }, () => `<i class="estrela" style="left:${Math.random() * 150}px;top:${Math.random() * 100}px;animation-delay:${Math.random() * 3}s"></i>`).join("")}</div>
        <div class="relogio" style="right:80px"><i class="h"></i><i class="m"></i><i class="s"></i></div>
      </div>
      <div class="chao"></div>
      <div class="planta-vaso" style="left:50px"></div>
      ${s.id !== "diretoria" ? `<div class="bebedouro" style="right:60px"></div>` : `<div class="planta-vaso" style="right:60px"></div>`}
      <div class="estacoes">${EQUIPE.filter((f) => f.sala === s.id).map(estacaoHtml).join("")}</div>
    </section>`).join("");
  irPara(salaAtual, true);
}

function estacaoHtml(f) {
  const v = f.visual || {};
  const linhas = Array.from({ length: 22 }, () => `<i style="width:${25 + Math.random() * 70}%;margin-left:${Math.random() < .35 ? 8 : 0}px"></i>`).join("");
  return `
  <div class="estacao livre" id="f-${f.id}" data-func="${f.id}">
    <div class="balao" id="b-${f.id}"></div>
    <div class="cena">
      <div class="zzz">z</div><div class="sino">🔔</div>
      <div class="cadeira"></div>
      <div class="pessoa ${f.robo ? "robo" : ""} ${f.oculos ? "oculos" : ""}" style="--pele:${v.pele};--cabelo:${v.cabelo};--roupa:${v.roupa}">
        <div class="cabeca"><div class="cabelo"></div><div class="olho"></div><div class="boca"></div></div>
        <div class="corpo"></div><div class="braco"></div>
      </div>
      <div class="monitor"><div class="tela"><div class="codigo">${linhas}</div><div class="protetor">${f.robo ? "⚙️" : "☁️"}</div><div class="selo"></div></div></div>
      <div class="mesa"><div class="tampo"></div><div class="perna"></div><div class="frente"></div><div class="teclado"></div><div class="caneca"></div><div class="vapor"></div></div>
    </div>
    <div class="placa"><b>${esc(f.nome)}<span class="cont" id="c-${f.id}"></span></b><span>${esc(f.cargo)}</span><span class="st" id="s-${f.id}">livre</span></div>
  </div>`;
}

// ---------------------------------------------------------------- navegação
function irPara(i, instantaneo) {
  salaAtual = Math.max(0, Math.min(SALAS.length - 1, i));
  localStorage.setItem("escritorio.sala", salaAtual);
  const t = $("#trilha");
  if (instantaneo) { t.style.transition = "none"; requestAnimationFrame(() => (t.style.transition = "")); }
  t.style.transform = `translateX(-${salaAtual * 100}%)`;
  document.querySelectorAll(".comodo").forEach((c, n) => c.classList.toggle("aqui", n === salaAtual));
  $("#ant").disabled = salaAtual === 0;
  $("#prox").disabled = salaAtual === SALAS.length - 1;
}
$("#ant").onclick = () => { $("#seguir").checked = false; irPara(salaAtual - 1); };
$("#prox").onclick = () => { $("#seguir").checked = false; irPara(salaAtual + 1); };
document.addEventListener("keydown", (e) => {
  if (e.key === "Escape") return fecharGaveta();
  if ($("#gaveta").classList.contains("aberta")) return;
  if (e.key === "ArrowLeft") $("#ant").click();
  if (e.key === "ArrowRight") $("#prox").click();
});
document.addEventListener("click", (e) => {
  const c = e.target.closest("[data-sala]");
  if (c) { $("#seguir").checked = false; return irPara(Number(c.dataset.sala)); }
  const f = e.target.closest("[data-func]");
  if (f) abrirFuncionario(f.dataset.func);
});
$("#seguir").onchange = () => { localStorage.setItem("escritorio.seguir", $("#seguir").checked ? "1" : "0"); if ($("#seguir").checked && salaDoTrabalho != null) irPara(salaDoTrabalho); };
$("#seguir").checked = localStorage.getItem("escritorio.seguir") !== "0";

// ---------------------------------------------------------------- dados
async function atualizar() {
  try {
    const r = await fetch("/api/estado", { cache: "no-store" });
    const txt = await r.text();
    $("#aovivo").className = "aovivo ok";
    if (txt === ultimoJson) return;
    ultimoJson = txt; estado = JSON.parse(txt);
    desenhar();
  } catch {
    $("#aovivo").className = "aovivo erro"; $("#aovivo span").textContent = "escritório offline";
  }
}
setInterval(atualizar, 2000);
setInterval(tique, 1000);
atualizar();

function tique() {
  const d = new Date();
  document.querySelectorAll(".relogio").forEach((r) => {
    r.querySelector(".h").style.transform = `rotate(${(d.getHours() % 12) * 30 + d.getMinutes() / 2}deg)`;
    r.querySelector(".m").style.transform = `rotate(${d.getMinutes() * 6}deg)`;
    r.querySelector(".s").style.transform = `rotate(${d.getSeconds() * 6}deg)`;
  });
  const noite = d.getHours() >= 18 || d.getHours() < 6;
  document.querySelectorAll(".janela").forEach((j) => j.classList.toggle("noite", noite));
  if (!estado) return;
  const seg = Math.round((Date.now() - data(estado.geradoEm)) / 1000);
  if ($("#aovivo").classList.contains("ok")) $("#aovivo span").textContent = "ao vivo · " + (seg < 3 ? "agora" : `há ${seg}s`);
  document.querySelectorAll("[data-desde]").forEach((el) => (el.textContent = duracao(Date.now() - data(el.dataset.desde))));
}

function projeto() { return estado?.projetos.find((p) => p.nome === projetoSel); }

function desenhar() {
  const nomes = estado.projetos.map((p) => p.nome);
  if (!nomes.includes(projetoSel)) projetoSel = nomes[0];
  const sel = $("#projeto");
  sel.innerHTML = nomes.map((n) => `<option ${n === projetoSel ? "selected" : ""}>${esc(n)}</option>`).join("");
  sel.onchange = () => { projetoSel = sel.value; localStorage.setItem("painel.projeto", projetoSel); desenhar(); };
  if (montadoPara !== projetoSel) { montar(); montadoPara = projetoSel; }
  const p = projeto();
  if (!p) return;

  const abertos = p.jobs.filter((j) => j.status !== "finalizado");
  const job = abertos.filter((j) => j.tipo === "issue").at(-1) || abertos.filter((j) => j.tipo === "prd").at(-1);
  const fluxo = job ? FLUXO[job.tipo] : [];
  const atual = job ? chaveEtapa(job.etapa) : null;
  const iAtual = fluxo.indexOf(atual);
  const issue = job?.tipo === "issue" ? p.issues.find((i) => String(i.numero) === String(job.ref)) : null;
  const ref = job ? (job.tipo === "issue" ? `#${job.ref}` : `o PRD ${job.ref}`) : "";
  const chamando = abertos.filter((j) => j.status === "aguardando-voce" || j.status === "parado-limite" || j.duvida);
  const ultimaEtapa = job ? [...job.historico].reverse().find((h) => h.evento.startsWith("etapa:")) : null;

  const ocupadas = new Set(), chamadas = new Set();
  let salaTrabalho = null;

  for (const f of EQUIPE) {
    let st = "livre", balao = "", status = "livre ☕";
    const minha = f.chaves.includes(atual);
    const iMinha = Math.max(...f.chaves.map((k) => fluxo.indexOf(k)));
    if (f.id === "voce" && chamando.length) {
      const j = chamando[0], e = chaveEtapa(j.etapa), nome = j.tipo === "issue" ? `#${j.ref}` : `PRD ${j.ref}`;
      st = "esperando";
      balao = j.status === "parado-limite" ? `⛔ ${nome} bateu o limite de rodadas. Preciso decidir!`
        : j.duvida ? `❓ A equipe tem uma dúvida na ${nome}`
        : e === "pr" ? `PR da ${nome} pronto. Aprovo o merge?` : e === "aguardando-aprovacao-lista" ? "Lista de issues pra eu aprovar!" : `${nome} esperando minha decisão`;
      status = `esperando você · <span data-desde="${j.atualizadoEm}"></span>`;
    } else if (job && minha && job.status === "parado-limite") {
      st = "parado"; balao = `Não consegui em ${job.rodadas} rodadas… preciso de ajuda`; status = "parado no limite";
    } else if (job && minha && job.duvida) {
      st = "duvida"; balao = `Tenho uma dúvida sobre ${ref}`; status = "esperando resposta";
    } else if (job && minha && job.status === "ativo") {
      st = "trabalhando";
      balao = falaTrabalho(f.id, job, ref, issue);
      status = `trabalhando · <span data-desde="${ultimaEtapa?.quando || job.atualizadoEm}"></span>`;
    } else if (job && iMinha >= 0 && iMinha < iAtual) {
      st = "feito"; balao = `Fiz minha parte em ${ref} ✓`; status = "entregue ✓";
    } else {
      const ult = ultimaVez(p, f);
      if (ult) status = `livre · última às ${hora(ult)}`;
      if (ult && Date.now() - data(ult) > 30 * 60 * 1000) st = "livre dormindo";
      balao = ult ? "Esperando a próxima tarefa ☕" : "Ainda não trabalhei neste projeto";
    }
    const el = $(`#f-${f.id}`);
    const cls = `estacao ${st}`;
    if (el.className !== cls) el.className = cls;
    $(`#b-${f.id}`).innerHTML = esc(balao).replace(/^(.*)$/, "$1");
    $(`#s-${f.id}`).innerHTML = status;
    const n = contarTarefas(p, f);
    $(`#c-${f.id}`).textContent = n ? `${n}×` : "";
    if (st === "trabalhando" || st === "duvida" || st === "parado") { ocupadas.add(f.sala); salaTrabalho ??= f.sala; }
    if (st === "esperando") { chamadas.add(f.sala); salaTrabalho ??= f.sala; }
  }

  document.querySelectorAll(".comodo").forEach((c, i) => {
    const id = SALAS[i].id;
    c.classList.toggle("ocupado", ocupadas.has(id));
    c.classList.toggle("chamando", chamadas.has(id));
  });
  SALAS.forEach((s) => $(`#sala-${s.id}`).classList.toggle("apagada", !ocupadas.has(s.id) && !chamadas.has(s.id)));

  desenharLousas(p, job, issue);
  desenharLetreiro(p);

  const idx = SALAS.findIndex((s) => s.id === salaTrabalho);
  if (idx >= 0 && idx !== salaDoTrabalho) { salaDoTrabalho = idx; if ($("#seguir").checked) irPara(idx); }
  tique();
}

function falaTrabalho(id, job, ref, issue) {
  const gates = job.historico.filter((h) => h.evento.startsWith("etapa: gate")).length;
  switch (id) {
    case "planner": return `Escrevendo a spec da ${ref}…`;
    case "builder": return job.rodadas ? `Corrigindo a ${ref} (rodada ${job.rodadas}/${estado.maxRodadas})` : `Implementando a ${ref}: ${issue?.titulo?.slice(0, 40) || ""}…`;
    case "gate": return `Rodando checks.sh na ${ref} (tentativa ${gates})`;
    case "revisor": return `Revisando o diff da ${ref} com a sua skill…`;
    case "revprd": return `Conferindo se o PRD ${job.ref} tem lacunas…`;
    case "decomp": return `Quebrando o PRD em issues…`;
    case "merge": return `Fazendo o merge da ${ref} 🚀`;
    default: return `Trabalhando em ${ref}`;
  }
}

function eventosDo(p, f) {
  return p.jobs.flatMap((j) => j.historico.filter((h) => h.evento.startsWith("etapa:") && f.chaves.includes(chaveEtapa(h.evento.slice(6).trim()))));
}
function contarTarefas(p, f) {
  if (f.id === "merge") return p.jobs.filter((j) => j.tipo === "issue" && j.status === "finalizado").length;
  return eventosDo(p, f).length;
}
function ultimaVez(p, f) {
  if (f.id === "merge") return p.jobs.filter((j) => j.tipo === "issue" && j.finalizadoEm).map((j) => j.finalizadoEm).sort().at(-1);
  return eventosDo(p, f).map((h) => h.quando).sort().at(-1);
}

function desenharLousas(p, job, issue) {
  const cont = (c) => p.issues.filter((i) => i.coluna === c).length;
  const total = p.issues.length, feitas = cont("concluida"), pct = total ? Math.round((feitas / total) * 100) : 0;
  const prds = p.jobs.filter((j) => j.tipo === "prd");
  $("#lousa-produto").innerHTML = `<h5>PRDs</h5>${prds.map((j) => `<div class="grande">${esc(j.ref)}</div>
    <div class="pps"><span class="pp ${j.status === "finalizado" ? "g" : "y"}">${j.status === "finalizado" ? "issues criadas" : esc(j.etapa)}</span>
    <span class="pp c">${total} issues</span>${j.duracaoMin != null ? `<span class="pp b">${j.duracaoMin} min</span>` : ""}</div>`).join("") || "<div class='grande'>Nenhum PRD ainda</div>"}`;
  $("#lousa-engenharia").innerHTML = job?.tipo === "issue"
    ? `<h5>Em produção agora</h5><div class="grande">#${esc(job.ref)} ${esc(issue?.titulo || "")}</div>
       <div class="pps"><span class="pp y">risco ${esc(issue?.risco || "?")}</span><span class="pp c">etapa: ${esc(chaveEtapa(job.etapa))}</span></div>`
    : `<h5>Próxima da fila</h5><div class="grande">${(() => { const n = p.issues.find((i) => i.coluna === "liberada"); return n ? `#${n.numero} ${esc(n.titulo)}` : "Fila vazia"; })()}</div>
       <div class="pps"><span class="pp g">${cont("liberada")} liberadas</span><span class="pp c">${cont("bloqueada")} bloqueadas</span></div>`;
  const fin = p.jobs.filter((j) => j.tipo === "issue" && j.status === "finalizado");
  const gates = p.jobs.reduce((a, j) => a + j.historico.filter((h) => h.evento.startsWith("etapa: gate")).length, 0);
  const prim = fin.length ? Math.round((fin.filter((j) => j.rodadas === 0).length / fin.length) * 100) : 0;
  $("#lousa-qualidade").innerHTML = `<h5>Qualidade</h5><div class="grande">${prim}% aprovadas de primeira</div>
    <div class="pps"><span class="pp b">${gates} gates rodados</span><span class="pp p">${fin.reduce((a, j) => a + j.rodadas, 0)} rodadas de correção</span>
    ${job?.tipo === "issue" ? `<span class="pp y">${esc("#" + job.ref)}: ${job.rodadas}/${estado.maxRodadas} rodadas</span>` : ""}</div>`;
  $("#lousa-diretoria").innerHTML = `<h5>Quadro de issues · ${esc(p.nome)}</h5>
    <div class="pps"><span class="pp c">${cont("bloqueada")} bloqueadas</span><span class="pp b">${cont("liberada")} na fila</span>
    <span class="pp y">${cont("producao")} produzindo</span><span class="pp p">${cont("aguardando") + cont("parada")} com você</span><span class="pp g">${feitas} concluídas</span></div>
    <div class="barrinha"><i style="width:${pct}%"></i></div><div style="margin-top:4px;color:#475569">${pct}% do PRD entregue</div>`;
}

function desenharLetreiro(p) {
  const evs = p.atividade.slice(0, 8).map((a) => `<span>📣 ${hora(a.quando)} <b>${esc(a.job)}</b> · ${esc(a.evento)}</span>`).join("");
  const t = evs || "<span>Escritório em silêncio…</span>";
  $("#letreiro").innerHTML = `<div>${t}${t}</div>`;
}

// ---------------------------------------------------------------- gaveta do funcionário
$("#fechar").onclick = fecharGaveta; $("#veu").onclick = fecharGaveta;
function fecharGaveta() { $("#gaveta").classList.remove("aberta"); $("#veu").classList.remove("aberto"); }

function abrirFuncionario(id, escolhido) {
  const p = projeto(), f = EQUIPE.find((x) => x.id === id);
  if (!p || !f) return;
  // jobs do mais novo para o mais antigo; pega o primeiro que tem algum arquivo deste funcionário
  const casa = (job, padrao) => job.arquivos.filter((a) => padrao.endsWith("*.log") ? /^gate-\d+\.log$/.test(a) : a === padrao);
  const jobs = [...p.jobs].reverse().filter((j) => !f.tipoJob || j.tipo === f.tipoJob);
  let job = null, arqs = [];
  for (const j of jobs) { arqs = f.arq.flatMap((pd) => casa(j, pd)); if (arqs.length) { job = j; break; } }
  $("#gavetaTitulo").textContent = `${f.nome} · ${f.cargo}`;
  $("#gaveta").classList.add("aberta"); $("#veu").classList.add("aberto");
  if (!job) { $("#gavetaAbas").innerHTML = ""; $("#gavetaCorpo").innerHTML = `<div class="vazio">${esc(f.nome)} ainda não produziu nada neste projeto.</div>`; return; }
  arqs = arqs.sort().reverse();
  const arq = escolhido || arqs[0];
  $("#gavetaAbas").innerHTML = arqs.map((a) => `<button class="aba ${a === arq ? "ativa" : ""}" data-a="${esc(a)}">${esc(rotulo(a))} · ${esc(job.id)}</button>`).join("");
  $("#gavetaAbas").onclick = (e) => { const a = e.target.closest("[data-a]"); if (a) abrirFuncionario(id, a.dataset.a); };
  $("#gavetaCorpo").innerHTML = `<div class="vazio">carregando…</div>`;
  lerArquivoHtml(p.nome, job.id, arq).then((h) => ($("#gavetaCorpo").innerHTML = h))
    .catch(() => ($("#gavetaCorpo").innerHTML = `<div class="vazio">Não consegui ler ${esc(arq)}.</div>`));
}

// link direto para uma sala: escritorio.html#sala=2
const salaNoLink = location.hash.match(/sala=(\d)/);
if (salaNoLink) { salaAtual = Number(salaNoLink[1]); $("#seguir").checked = false; }
