# Inventaire d'un depot .NET (lecture seule, ne modifie rien)
# Usage : copier ce fichier (Copy raw file), puis dans PowerShell a la racine du depot :
#   & ([scriptblock]::Create((Get-Clipboard -Raw).TrimStart([char]0xFEFF))) | Out-File -Encoding utf8 "$env:TEMP\repo-inventory.txt"
# Fichier volontairement en ASCII sans BOM (compatible copier-coller et Windows PowerShell 5.1).
# Relire le fichier avant de le transmettre et masquer ce qui est confidentiel.

$ErrorActionPreference = 'SilentlyContinue'
$exclude = '\\(bin|obj|packages|node_modules|\.git)\\'
function Files($patterns) { Get-ChildItem -Recurse -File -Include $patterns | Where-Object { $_.FullName -notmatch $exclude } }
function Grep($files, $pattern) {
  $files | Select-String -Pattern $pattern | ForEach-Object {
    "{0}:{1}: {2}" -f ($_.Path.Replace((Get-Location).Path, '.')), $_.LineNumber, $_.Line.Trim()
  }
}
function Section($t) { ""; "==================== $t ====================" }

$cs = Files @('*.cs')
$js = Files @('*.js') | Where-Object { $_.Name -notmatch '\.min\.js$' }
$web = Files @('*.html', '*.htm', '*.cshtml', '*.aspx')
$cfg = Files @('*.config', '*.xml', '*.xsd', '*.json')

Section '01. Historique git'
git rev-list --count HEAD
git log --reverse --date=short --format='%ad %h %s' | Select-Object -First 3
git log -5 --date=short --format='%ad %h %s'
git shortlog -sn --all | Select-Object -First 10

Section '02. Commits securite (xss, vuln, cve, secu, faille, injection)'
git log -i --all --date=short --format='%ad %h %s' -E --grep='xss|vuln|cve|s.cu|faille|inject|csrf|origin'

Section '03. Detail des commits de mars 2024 (fichiers touches)'
git log --since=2024-03-01 --until=2024-04-01 --date=short --stat --format='--- %ad %h %s'

Section '04. Solutions et projets'
Files @('*.sln', '*.csproj', '*.vbproj', '*.wixproj', '*.vdproj') | ForEach-Object { $_.FullName.Replace((Get-Location).Path, '.') }

Section '05. Frameworks cibles et type de sortie'
Grep (Files @('*.csproj')) 'TargetFrameworkVersion|<TargetFramework|OutputType|PlatformTarget|Prefer32Bit'

Section '06. Dependances NuGet et DLL referencees'
Grep (Files @('packages.config')) '<package '
Grep (Files @('*.csproj')) 'PackageReference|<Reference Include|HintPath'

Section '07. Volume de code'
"C#  : {0} fichiers, {1} lignes" -f $cs.Count, (($cs | Get-Content | Measure-Object -Line).Lines)
"JS  : {0} fichiers, {1} lignes" -f $js.Count, (($js | Get-Content | Measure-Object -Line).Lines)
"Web : {0} fichiers" -f $web.Count

Section '08. Plugins et modules (interfaces, implementations)'
Grep $cs 'interface\s+I\w*(Plugin|Module|Handler)|class\s+\w+\s*:\s*[\w\.,\s]*(Plugin|Module|Handler)|STATUS_\w+'

Section '09. Service Windows et processus'
Grep $cs 'ServiceBase|OnStart\(|OnStop\(|OnSessionChange|CanHandleSessionChangeEvent|ServiceInstaller|Process\.Start|ProcessStartInfo|AppDomain\.CreateDomain'

Section '10. Ecoute reseau (WebSocket, HTTP, ports)'
Grep $cs 'HttpListener|TcpListener|Socket\(|WebSocket|Fleck|SuperWebSocket|SignalR|Owin|Nancy|ServiceHost|WebServiceHost|Prefixes\.Add|IPAddress\.Any|0\.0\.0\.0|http://\+|http://\*|localhost:\d+|127\.0\.0\.1'
Grep $cfg 'port|Port|url|Url|localhost|127\.0\.0\.1|ws://|wss://|https?://'

Section '11. Controles de securite (origine, auth, TLS)'
Grep $cs 'Origin|Access-Control-Allow|Authorization|Authenticate|Principal|WindowsIdentity|DirectoryServices|LdapConnection|X509|Certificate|SslStream|Ssl|Tls|wss://|https://|Token|Csrf|AntiForgery'

Section '12. Operations sensibles (execution, fichiers, serialisation, XML)'
Grep $cs 'Process\.Start|\.Kill\(|File\.(Delete|Move|Copy|WriteAll|Open|Read)|Directory\.(Delete|Move|GetFiles|EnumerateFiles)|Path\.Combine|Path\.GetFullPath|BinaryFormatter|JavaScriptSerializer|TypeNameHandling|NetDataContractSerializer|XmlDocument|XmlReader|DtdProcessing|XmlResolver|Registry\.'

Section '13. Session 0 et interface utilisateur'
Grep $cs 'MessageBox|System\.Windows\.Forms|\bForm\b|CreateProcessAsUser|WTSQueryUserToken|WTSGetActiveConsoleSessionId|WTSEnumerateSessions|Console\.Beep|CopyFromScreen|BitBlt|Graphics\.FromHwnd'

Section '14. Fonctions exposees cote JavaScript'
Grep $js '\b\w+\s*\.\s*\w+\s*=\s*function|^\s*\w+\s*:\s*function\s*\(|^\s*function\s+\w+\s*\('
"--- fichiers JS"
$js | ForEach-Object { $_.FullName.Replace((Get-Location).Path, '.') }

Section '15. Dispatch des appels (routage nom de fonction vers plugin)'
Grep $cs 'switch\s*\(.*(method|action|function|command)|case\s+"\w+\.\w+"|Invoke\(|GetMethod\(|Activator\.CreateInstance|Assembly\.Load'

Section '16. Pages HTML d administration et rendu (XSS)'
Grep ($cs + $web + $js) 'innerHTML|document\.write|\.html\(|eval\(|HtmlEncode|HtmlAttributeEncode|AntiXss|Response\.Write|Content-Type'

Section '17. Logs, perfs, erreurs'
Grep $cs 'log4net|NLog|Serilog|EventLog|PerformanceCounter|Stopwatch'

Section '18. Fichiers de configuration, installation et tests'
$cfg | Where-Object { $_.Name -notmatch '^packages\.config$' } | ForEach-Object { $_.FullName.Replace((Get-Location).Path, '.') }
Files @('*.wxs', '*.iss', '*.nsi', '*.msi', '*.ps1', '*.bat', '*.cmd') | ForEach-Object { $_.FullName.Replace((Get-Location).Path, '.') }
"--- projets de test"
Files @('*.csproj') | Where-Object { $_.Name -match 'Test' } | ForEach-Object { $_.Name }
Grep $cs '\[TestMethod\]|\[Test\]|\[Fact\]' | Measure-Object | ForEach-Object { "Nombre de tests : $($_.Count)" }
