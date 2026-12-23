#:sdk Microsoft.NET.Sdk.Web
#:property PublishAot=false

// Painel da fábrica — servidor SOMENTE LEITURA do estado da fábrica.
// Lê projetos/*.md e execucoes/<projeto>/<job>/ e serve o painel em http://127.0.0.1:5090.
// Nunca escreve nada: quem escreve estado continua sendo o bin/job.sh.
//
//   dotnet run painel/painel.cs -- <raiz-da-fabrica>      (ou dê duplo clique em painel.cmd)

using System.Text.RegularExpressions;

var raiz = ResolverRaiz(args);
var execDir = Path.Combine(raiz, "execucoes");
var projDir = Path.Combine(raiz, "projetos");
var wwwDir = Path.Combine(raiz, "painel", "www");
const int MaxRodadas = 3;
// Arquivos de um job que o painel pode mostrar (lista fechada: nada de caminho livre).
var permitidos = new Regex(@"^(spec|review|parecer-prd|duvida|resposta-duvida|pr-body)\.md$|^gate-\d+\.log$|^historico\.log$");

var builder = WebApplication.CreateBuilder(new WebApplicationOptions { Args = [], WebRootPath = wwwDir });
var porta = Environment.GetEnvironmentVariable("PAINEL_PORTA") ?? "5090";
builder.WebHost.UseUrls($"http://127.0.0.1:{porta}");
builder.Logging.SetMinimumLevel(LogLevel.Warning);
var app = builder.Build();

app.UseDefaultFiles();
app.UseStaticFiles();

app.MapGet("/api/estado", () => Results.Json(new
{
    geradoEm = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss"),
    raiz,
    maxRodadas = MaxRodadas,
    projetos = LerProjetos()
}));

app.MapGet("/api/arquivo", (string projeto, string job, string nome) =>
{
    if (!Seguro(projeto) || !Seguro(job) || !permitidos.IsMatch(nome)) return Results.BadRequest();
    var f = Path.Combine(execDir, projeto, job, nome);
    return File.Exists(f) ? Results.Text(LerTexto(f), "text/plain; charset=utf-8") : Results.NotFound();
});

Console.WriteLine($"Painel da fábrica em http://127.0.0.1:{porta}  (raiz: {raiz})");
app.Run();

// ---------------------------------------------------------------------------

List<object> LerProjetos()
{
    var lista = new List<object>();
    if (!Directory.Exists(projDir)) return lista;
    foreach (var ficha in Directory.GetFiles(projDir, "*.md").Where(f => !Path.GetFileName(f).StartsWith('_')).Order())
    {
        var kv = LerFicha(ficha);
        var nome = Path.GetFileNameWithoutExtension(ficha);
        var jobs = LerJobs(nome);
        lista.Add(new
        {
            nome,
            status = kv.GetValueOrDefault("status"),
            repo = kv.GetValueOrDefault("repo"),
            caminho = kv.GetValueOrDefault("caminho"),
            stack = kv.GetValueOrDefault("stack"),
            jobs,
            issues = MontarIssues(nome, jobs),
            atividade = LerAtividade(nome)
        });
    }
    return lista;
}

List<Dictionary<string, object?>> LerJobs(string projeto)
{
    var res = new List<Dictionary<string, object?>>();
    var d = Path.Combine(execDir, projeto);
    if (!Directory.Exists(d)) return res;
    foreach (var jd in Directory.GetDirectories(d))
    {
        var id = Path.GetFileName(jd);
        if (id.Contains('.')) continue;                    // job antigo arquivado (issue-3.20261219-...)
        var est = Path.Combine(jd, "estado.txt");
        if (!File.Exists(est)) continue;
        var kv = LerKv(est);
        var arquivos = Directory.GetFiles(jd).Select(Path.GetFileName).Where(n => permitidos.IsMatch(n!)).Order().ToList();
        var temDuvida = File.Exists(Path.Combine(jd, "duvida.md")) && !File.Exists(Path.Combine(jd, "resposta-duvida.md"));
        res.Add(new()
        {
            ["id"] = id,
            ["tipo"] = kv.GetValueOrDefault("tipo"),
            ["ref"] = kv.GetValueOrDefault("ref"),
            ["etapa"] = kv.GetValueOrDefault("etapa"),
            ["status"] = kv.GetValueOrDefault("status"),
            ["rodadas"] = int.TryParse(kv.GetValueOrDefault("rodadas"), out var r) ? r : 0,
            ["criadoEm"] = kv.GetValueOrDefault("criado_em"),
            ["atualizadoEm"] = kv.GetValueOrDefault("atualizado_em"),
            ["finalizadoEm"] = kv.GetValueOrDefault("finalizado_em"),
            ["duracaoMin"] = int.TryParse(kv.GetValueOrDefault("duracao_min"), out var m) ? m : null,
            ["criadoEpoch"] = long.TryParse(kv.GetValueOrDefault("criado_epoch"), out var e) ? e : null,
            ["duvida"] = temDuvida,
            ["arquivos"] = arquivos,
            ["historico"] = LerHistorico(Path.Combine(jd, "historico.log"))
        });
    }
    return res.OrderBy(j => j["criadoEm"] as string).ToList();
}

// Junta as issues decompostas pelos jobs de PRD (issues/*.md + mapa.txt) com o estado dos jobs de issue.
List<object> MontarIssues(string projeto, List<Dictionary<string, object?>> jobs)
{
    var issues = new List<(int num, string titulo, string risco, List<int> deps, string prd)>();
    foreach (var prdJob in jobs.Where(j => (string?)j["tipo"] == "prd"))
    {
        var jd = Path.Combine(execDir, projeto, (string)prdJob["id"]!);
        var mapa = new Dictionary<int, int>();
        var mf = Path.Combine(jd, "mapa.txt");
        if (File.Exists(mf))
            foreach (var l in File.ReadAllLines(mf))
            {
                var p = l.Trim().Split(' ');
                if (p.Length == 2 && int.TryParse(p[0], out var a) && int.TryParse(p[1].TrimStart('#'), out var b)) mapa[a] = b;
            }
        var idir = Path.Combine(jd, "issues");
        if (!Directory.Exists(idir)) continue;
        foreach (var f in Directory.GetFiles(idir, "*.md").Order())
        {
            var m = Regex.Match(Path.GetFileName(f), @"^(\d+)");
            if (!m.Success || !mapa.TryGetValue(int.Parse(m.Value), out var num)) continue;
            var txt = LerTexto(f);
            var titulo = Regex.Match(txt, @"^titulo:\s*(.+)$", RegexOptions.Multiline).Groups[1].Value.Trim();
            var risco = Regex.Match(txt, @"^risco:\s*(.+)$", RegexOptions.Multiline).Groups[1].Value.Trim();
            var depTxt = Regex.Match(txt, @"## Depende de\s*\n(.+)").Groups[1].Value;
            var deps = Regex.Matches(depTxt, @"#?(\d+)").Select(x =>
            {
                var v = int.Parse(x.Groups[1].Value);
                return x.Value.StartsWith('#') ? v : mapa.GetValueOrDefault(v, v);
            }).ToList();
            issues.Add((num, titulo, risco, deps, (string)prdJob["ref"]!));
        }
    }

    var porIssue = jobs.Where(j => (string?)j["tipo"] == "issue").ToDictionary(j => (string)j["ref"]!, j => j);
    var concluidas = porIssue.Where(p => (string?)p.Value["status"] == "finalizado").Select(p => p.Key).ToHashSet();

    return issues.OrderBy(i => i.num).Select(i =>
    {
        porIssue.TryGetValue(i.num.ToString(), out var job);
        var faltam = i.deps.Where(d => !concluidas.Contains(d.ToString())).ToList();
        string coluna = job is null
            ? (faltam.Count == 0 ? "liberada" : "bloqueada")
            : (string?)job["status"] switch
            {
                "finalizado" => "concluida",
                "aguardando-voce" => "aguardando",
                "parado-limite" => "parada",
                _ => (bool)job["duvida"]! ? "aguardando" : "producao"
            };
        return (object)new { numero = i.num, i.titulo, i.risco, dependeDe = i.deps, faltam, coluna, i.prd, job = job?["id"] };
    }).ToList();
}

List<object> LerAtividade(string projeto)
{
    var d = Path.Combine(execDir, projeto);
    if (!Directory.Exists(d)) return [];
    return Directory.GetDirectories(d)
        .Where(jd => !Path.GetFileName(jd).Contains('.'))
        .SelectMany(jd => LerHistorico(Path.Combine(jd, "historico.log")).Select(h => new { job = Path.GetFileName(jd), h.quando, h.evento }))
        .OrderByDescending(x => x.quando).Take(40).Cast<object>().ToList();
}

List<Evento> LerHistorico(string f)
{
    if (!File.Exists(f)) return [];
    return File.ReadAllLines(f).Select(l => l.TrimEnd('\r')).Where(l => l.Length > 21)
        .Select(l => new Evento(l[..19], l[19..].Trim())).ToList();
}

static Dictionary<string, string> LerKv(string f)
{
    var d = new Dictionary<string, string>();
    foreach (var l in File.ReadAllLines(f))
    {
        var i = l.IndexOf(':');
        if (i > 0 && !l.StartsWith('#') && !l.StartsWith('|')) d.TryAdd(l[..i].Trim(), l[(i + 1)..].Trim());
    }
    return d;
}

// Ficha do portfólio: tabela "| Rótulo | Valor |". Devolve pelas chaves dos scripts.
// Mesmo mapa de ficha_rotulo() em bin/lib.sh.
static Dictionary<string, string> LerFicha(string f)
{
    var rotulos = new Dictionary<string, string>
    {
        ["Pasta"] = "caminho", ["Repositório"] = "repo", ["Cliente"] = "cliente", ["Status"] = "status",
        ["Tipo"] = "tipo", ["Stack"] = "stack", ["Contrato OK"] = "contrato_ok", ["Criado em"] = "criado_em",
        ["Faturamento mensal"] = "faturamento_mensal", ["Custo estimado"] = "custo_estimado",
    };
    var d = new Dictionary<string, string>();
    foreach (var l in File.ReadAllLines(f))
    {
        if (!l.StartsWith('|')) continue;
        var p = l.Split('|');
        if (p.Length < 3) continue;
        var rotulo = p[1].Trim();
        d.TryAdd(rotulos.GetValueOrDefault(rotulo, rotulo), p[2].Trim());
    }
    return d;
}

static string LerTexto(string f)
{
    using var fs = new FileStream(f, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete);
    using var sr = new StreamReader(fs);
    return sr.ReadToEnd().Replace("\r\n", "\n");
}

static bool Seguro(string s) => Regex.IsMatch(s, @"^[A-Za-z0-9_\-]+$");

static string ResolverRaiz(string[] args)
{
    foreach (var c in args.Concat([Directory.GetCurrentDirectory(), Path.Combine(Directory.GetCurrentDirectory(), "..")]))
        // execucoes/ não entra no teste: ela só existe depois do primeiro job.
        if (File.Exists(Path.Combine(c, "fluxo.md")) && File.Exists(Path.Combine(c, "bin", "lib.sh"))) return Path.GetFullPath(c);
    throw new InvalidOperationException("Não achei a raiz da fábrica (pasta com fluxo.md e bin/lib.sh). Passe o caminho como argumento.");
}

record Evento(string quando, string evento);
