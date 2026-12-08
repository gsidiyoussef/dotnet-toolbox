# dotnet-toolbox

Scripts utilitaires et notes techniques pour l'analyse et la maintenance de dépôts .NET.

## Contenu

| Dossier | Rôle |
|---|---|
| `scripts/inventory/` | Inventaire d'un dépôt : projets, frameworks, dépendances, structure |
| `scripts/security/` | Recherche de motifs à risque dans le code |
| `notes/` | Notes techniques (runtimes, TLS, services Windows...) |
| `tools/` | Outillage du dépôt lui-même (hooks git) |

## Mise en place après un clone

```powershell
powershell -ExecutionPolicy Bypass -File tools\install-hooks.ps1
```

Les hooks vérifient avant chaque commit le contenu, les noms de fichiers, la branche, le message et l'identité git par rapport à une liste locale de termes (`.git/hooks/forbidden-words.txt`, jamais versionnée).

## Règles

- Scripts en lecture seule, génériques, applicables à n'importe quel dépôt.
- Aucun résultat d'exécution dans le dépôt (voir `.gitignore`).
