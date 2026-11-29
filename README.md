# corso_vendite - Declarative Automation Bundle

Progetto di laboratorio della Sessione 7. Il bundle deploya, per ogni ambiente:

| Risorsa            | Chiave bundle        | Cosa fa |
|--------------------|----------------------|---------|
| Schema UC          | `schema_kpi`         | `workspace.vendite_dev` / `workspace.vendite_prod` |
| Job SQL            | `kpi_vendite`        | silver → 2 tabelle gold → controlli qualità, sul SQL warehouse |
| Dashboard AI/BI    | `dashboard_vendite`  | KPI, trend e filtri sulle tabelle gold del proprio ambiente |

```
corso_vendite/
├── databricks.yml                  # bundle, variabili, target dev/prod
├── resources/
│   ├── schema.yml
│   ├── kpi_vendite.job.yml
│   └── vendite.dashboard.yml
├── src/
│   ├── 01_silver_vendite.sql
│   ├── 02_gold_kpi_giornalieri.sql
│   ├── 03_gold_kpi_prodotti.sql
│   ├── 04_controlli_qualita.sql
│   └── vendite.lvdash.json         # dashboard serializzata
└── .github/workflows/bundle-ci-cd.yml
```

## Lab 3 - Da bundle init al deploy da riga di comando (~30 min)

### 0. Prerequisiti
- Databricks CLI aggiornata (`databricks -v`). Su Windows: `winget upgrade Databricks.DatabricksCLI`
- URL del workspace Free Edition (es. `https://dbc-xxxxxxxx-xxxx.cloud.databricks.com`)

### 1. Autenticazione (OAuth utente, si apre il browser)
Va fatta prima di `bundle init`, che si collega al workspace per leggere l'utente e i warehouse.
```bash
databricks auth login --host https://<workspace>.cloud.databricks.com --profile corso
export DATABRICKS_CONFIG_PROFILE=corso        # PowerShell: $env:DATABRICKS_CONFIG_PROFILE="corso"
databricks current-user me                    # verifica: risponde con il proprio utente
```

### 2. Creare il progetto con bundle init
Dalla cartella `lab/03_bundle/aula` (non deve contenere già `corso_vendite`):
```bash
databricks bundle init default-sql
#   project_name ........ corso_vendite
#   warehouse ........... Serverless Starter Warehouse
#   catalog ............. workspace
#   personal schemas .... no  ->  schema: vendite_dev
cd corso_vendite
databricks bundle validate                    # il progetto generato e' gia' un bundle valido
```
Il modello crea `databricks.yml`, un job di esempio in `resources/` e due file SQL di esempio in `src/`.

### 3. Dal modello al progetto del corso
Confrontare il `databricks.yml` generato con quello di questa cartella: niente `host` (arriva dal profilo
o dalle variabili d'ambiente), warehouse trovato per nome con `lookup`, schemi `vendite_dev`/`vendite_prod`
creati dal bundle. Poi sostituire l'esempio con i file del progetto (PowerShell, da `aula/corso_vendite`):
```powershell
Remove-Item -Recurse -Force resources, src, scratch
Copy-Item -Recurse -Force ..\..\corso_vendite\databricks.yml, ..\..\corso_vendite\resources, ..\..\corso_vendite\src .
```
Da qui in poi tutti i comandi si lanciano in `aula/corso_vendite`.

### 4. Validare e vedere il piano
```bash
databricks bundle validate            # target di default = dev
databricks bundle summary
databricks bundle plan                # cosa verrà creato / modificato / eliminato
```

### 5. Deploy ed esecuzione in DEV
```bash
databricks bundle deploy
databricks bundle run kpi_vendite
databricks bundle open dashboard_vendite
```
Osservare nel workspace: job `[dev <utente>] kpi_vendite_dev` con schedule **in pausa**, schema `vendite_dev`,
dashboard `[dev <utente>] Vendite Bakehouse (dev)`.

### 6. Modificare e ridistribuire
1. In `src/02_gold_kpi_giornalieri.sql` aggiungere la colonna `COUNT(DISTINCT id_cliente) AS clienti`.
2. `databricks bundle plan` → `databricks bundle deploy` → `databricks bundle run kpi_vendite`.
3. Rompere di proposito un controllo (es. `assert_true(COUNT(*) = 0, ...)` nel file 04) e osservare il job in errore
   e la mail di notifica. Poi ripristinare.

### 7. Dashboard as code
```bash
# riportare nel file locale le modifiche fatte nella UI alla dashboard deployata
databricks bundle generate dashboard --resource dashboard_vendite --watch --force

# importare la dashboard costruita a mano nel Lab 2 come nuova risorsa del bundle
databricks bundle generate dashboard --existing-path "/Workspace/Users/<email>/Vendite Bakehouse.lvdash.json" --key vendite_lab2
```

### 8. Promozione in PROD (manuale)
```bash
databricks bundle deploy --target prod
databricks bundle run kpi_vendite --target prod
```
Confrontare i nomi delle risorse di prod (nessun prefisso, schedule attivo) con quelle di dev.

## Lab 4 - CI/CD con GitHub Actions (~15 min)

1. Creare un repository GitHub vuoto e inizializzare la cartella `corso_vendite` come root del repository:
   ```bash
   git init -b main && git add . && git commit -m "Bundle corso_vendite"
   git remote add origin https://github.com/<utente>/corso_vendite.git && git push -u origin main
   ```
2. Nel workspace: **Settings → Developer → Access tokens → Generate new token** (scadenza breve, es. 7 giorni).
3. Nel repository GitHub, **Settings → Secrets and variables → Actions**:
   - *Variables*: `DATABRICKS_HOST` = URL del workspace
   - *Secrets*: `DATABRICKS_TOKEN` = token appena creato
4. **Settings → Environments → New environment** `production` con *Required reviewers* = sé stessi.
5. Creare un branch, modificare un file SQL, aprire una **Pull Request** → il workflow esegue
   `validate`, `plan`, `deploy` su dev e lancia il job (smoke test).
6. **Merge** della PR → il workflow chiede l'approvazione dell'environment `production` e poi esegue il deploy su prod.

> **Free Edition vs produzione.** Il token personale serve solo a scopo didattico. In un contesto aziendale il deploy
> va eseguito da un **service principal** con OAuth M2M, o meglio con **workload identity federation**
> (`DATABRICKS_AUTH_TYPE: github-oidc`), senza segreti a lunga durata, e su workspace o cataloghi separati per ambiente.

## Pulizia a fine corso
```bash
databricks bundle destroy --target dev
databricks bundle destroy --target prod
```
`destroy` elimina job, dashboard **e lo schema con le sue tabelle**.
