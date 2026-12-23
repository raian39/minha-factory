// Funções compartilhadas pelo painel e pelo escritório.
const $ = (s) => document.querySelector(s);
const esc = (s) => String(s ?? "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
const data = (s) => (s ? new Date(s.replace(" ", "T")) : null);
const hora = (s) => (s ? s.slice(11, 16) : "");

function chaveEtapa(etapa) {
  const e = (etapa || "").toLowerCase();
  if (e.startsWith("plan")) return "plan";
  if (e.startsWith("build")) return "build";
  if (e.startsWith("gate")) return "gate";
  if (e.startsWith("review")) return "review";
  if (e.startsWith("pr ")) return "pr";
  if (e.startsWith("merge")) return "merge";
  if (e.startsWith("criar")) return "criar";
  return e;
}

function duracao(ms) {
  if (!(ms >= 0)) return "";
  const s = Math.floor(ms / 1000), m = Math.floor(s / 60), h = Math.floor(m / 60);
  if (h) return `${h}h ${m % 60}min`;
  if (m) return `${m}min ${String(s % 60).padStart(2, "0")}s`;
  return `${s}s`;
}

function rotulo(a) {
  return { "spec.md": "📐 Spec", "review.md": "🔍 Review", "historico.log": "🕓 Histórico", "pr-body.md": "📝 Corpo do PR",
    "parecer-prd.md": "📋 Parecer PRD", "duvida.md": "❓ Dúvida", "resposta-duvida.md": "💬 Resposta" }[a]
    || a.replace(/^gate-(\d+)\.log$/, "🧪 Gate #$1");
}

// Markdown mínimo (títulos, listas, tabelas, código, negrito). Tudo escapado antes.
function markdown(src) {
  const inl = (s) => esc(s).replace(/`([^`]+)`/g, "<code>$1</code>").replace(/\*\*([^*]+)\*\*/g, "<b>$1</b>").replace(/_([^_\s][^_]*)_/g, "<i>$1</i>");
  const out = [], linhas = src.split("\n");
  for (let i = 0; i < linhas.length; i++) {
    const l = linhas[i];
    if (l.startsWith("```")) {
      const bloco = []; while (++i < linhas.length && !linhas[i].startsWith("```")) bloco.push(linhas[i]);
      out.push(`<pre><code>${esc(bloco.join("\n"))}</code></pre>`); continue;
    }
    if (/^\|.*\|\s*$/.test(l)) {
      const rows = []; while (i < linhas.length && /^\|.*\|\s*$/.test(linhas[i])) rows.push(linhas[i++]); i--;
      out.push("<table>" + rows.filter((r) => !/^\|[\s:|-]+\|\s*$/.test(r)).map((r, n) =>
        "<tr>" + r.trim().slice(1, -1).split("|").map((c) => `<${n ? "td" : "th"}>${inl(c.trim())}</${n ? "td" : "th"}>`).join("") + "</tr>").join("") + "</table>");
      continue;
    }
    const h = l.match(/^(#{1,4})\s+(.*)/);
    if (h) { out.push(`<h${h[1].length}>${inl(h[2])}</h${h[1].length}>`); continue; }
    if (/^\s*([-*]|\d+\.)\s+/.test(l)) {
      const it = []; while (i < linhas.length && /^\s*([-*]|\d+\.)\s+/.test(linhas[i])) it.push(linhas[i++].replace(/^\s*([-*]|\d+\.)\s+/, "")); i--;
      out.push("<ul>" + it.map((x) => `<li>${inl(x.replace(/^\[( |x)\]\s*/, (m, c) => (c === "x" ? "☑ " : "☐ ")))}</li>`).join("") + "</ul>"); continue;
    }
    if (l.trim()) out.push(`<p>${inl(l)}</p>`);
  }
  return out.join("\n");
}

// Lê um arquivo de job e devolve HTML pronto (markdown ou log).
async function lerArquivoHtml(projeto, job, nome) {
  const r = await fetch(`/api/arquivo?projeto=${encodeURIComponent(projeto)}&job=${encodeURIComponent(job)}&nome=${encodeURIComponent(nome)}`);
  if (!r.ok) throw new Error();
  const t = await r.text();
  return nome.endsWith(".md") ? `<div class="md">${markdown(t)}</div>` : `<div class="log">${esc(t)}</div>`;
}
