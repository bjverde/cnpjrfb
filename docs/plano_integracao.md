[← Voltar ao README](../README.md) | [Sumário da documentação](sumario.md)

# Plano de integração: cnpjrfb + CNPJ-full com um comando

Quem baixa o **[cnpjrfb](https://github.com/bjverde/cnpjrfb)** deve conseguir montar todo o ambiente com **um comando**, num script **Bash** (`montar-projeto.sh`) ou **PowerShell** (`montar-projeto.ps1`) equivalentes, no mesmo padrão do [adianti-starter](https://github.com/bjverde/adianti-starter).

Os dois projetos são complementares:

* **[CNPJ-full](https://github.com/bjverde/CNPJ-full)** (Python): baixa os dados da Receita Federal, carrega o banco e gera o grafo de relacionamentos.
* **cnpjrfb** (PHP / Adianti): sistema web que consulta esse banco e pede ao script Python o grafo em HTML, para mostrar na tela.

A partir da atualização para o Adianti 8.7 (issue [#67](https://github.com/bjverde/cnpjrfb/issues/67)), o cnpjrfb passa a versionar **só o código do sistema**. O Adianti, o FormDin5 e o CNPJ-full são baixados pelo script.

As etapas abaixo estão quebradas em **subtarefas prontas para virar Issues no GitHub**. Nenhuma foi criada ainda.

> [!NOTE]
> **Docker em espera.** Nada do Docker entra nesta fase (Dockerfile, venv do Python, PHP do container, opção `--docker` no script). Antes é preciso definir como o CNPJ-full terá o Python e os caminhos dentro do container. As partes que dependem disso estão marcadas como **em espera**.

---

## Visão geral

```mermaid
flowchart TD
    A["./montar-projeto.sh --tudo<br/>ou .\montar-projeto.ps1 -Tudo"] --> B["Lê montar-projeto.conf<br/>(ADIANTI_VERSAO, DATABASE_SCHEMA)"]
    B --> C["Baixa o adianti-fork-framework<br/>na versão fixa (tag v8.7.0.4)"]
    C --> D["Copia para www/cnpjrfb:<br/>atualiza o que está no .gitignore,<br/>preserva o que é versionado"]
    D --> E["Confere www/cnpjrfb/lib/VERSION<br/>e acrescenta DATABASE_SCHEMA no init.php"]
    E --> F["Baixa o FormDin5 (última versão)"]
    F --> G["Clona ou atualiza o CNPJ-full<br/>em www/cnpjrfb/app/CNPJ-full"]
    G --> H["Cria o .env (se não existir)<br/>e o .htaccess da pasta"]
    H --> I["Validação final"]
```

### O que fica versionado no cnpjrfb

Aplicando o `.gitignore` de referência (Issue 2) aos arquivos de hoje, dos 2.688 arquivos versionados em `www/cnpjrfb`, **159 ficam** e os outros passam a vir do script.

| Fica versionado (código do cnpjrfb) | Sai do repositório (vem do script) |
| --- | --- |
| `app/control/maindatabase/`, `app/control/controllers/`, `app/control/forms/`, `app/control/info/` | `lib/` (core do Adianti) e `vendor/` |
| `app/model/maindatabase/` | `app/lib/widget/FormDin5/` e demais `app/lib/*` |
| `app/config/application.php`, `maindatabase.php`, `palettes.php` | `app/templates/*` (o tema passa a ser o `adminbs5_v8` do framework; o `adminbs5_v7` sai) |
| `app/database/cnpjrfb.db`, `app/service/` do sistema | `app/control/admin/`, `app/control/start/` e demais telas do framework |
| `menu.xml`, `menu-top-public.xml`, `menu-bottom-public.xml`, `manifest.json`, `favicon.png` | `index.php`, `init.php`, `engine.php`, `cmd.php`, `download.php`, `crontab.php`, `LICENSE` |
| `app/output/grafos/` (só a pasta e o `.gitignore` dela) | `composer.json`, `composer.lock`, `app/lib/menu/AdiantiMenuBuilder.php` |

Os arquivos saem só da versão atual; o histórico do git continua com eles.

### Decisões já tomadas

| Assunto | Decisão |
| --- | --- |
| Base do Adianti | [adianti-fork-framework](https://github.com/bjverde/adianti-fork-framework) |
| Versão do Adianti | Fixa, **8.7.0.4**, lida de um arquivo de configuração. A versão é o texto depois do `v` na tag da release (`releases/tag/v8.7.0.4`). Depois de baixar, o script confere com `www/cnpjrfb/lib/VERSION` |
| FormDin5 | Sempre a última versão |
| Skills de IA | Não são baixadas (o `--comIA` do starter não existe aqui) |
| `vendor/` | Vem do fork (a tag `v8.7.0.4` já traz o `vendor/`). O PR [#53](https://github.com/bjverde/cnpjrfb/pull/53) do dependabot foi fechado |
| `init.php` | Vem do framework. O script acrescenta no fim a linha do `DATABASE_SCHEMA`, com o valor do arquivo de configuração |
| Tema | `adminbs5_v8`, do framework. A chave `theme` do `application.php` muda para `adminbs5_v8` |
| `application.php` | Fica o do cnpjrfb. A única mudança agora é a chave `theme`; o resto será revisado à mão depois |
| `menu.xml` | Do cnpjrfb (versionado) |
| `composer.json` | Vem do framework (pede os mesmos pacotes que o do cnpjrfb) |
| `app/output` | Só `app/output/grafos` fica versionada; o resto de `app/output` é ignorado |
| `.gitignore` | Cópia do [`.gitignore.exemplo-proj` do adianti-fork-template](https://github.com/bjverde/adianti-fork-template/blob/master/template/.gitignore.exemplo-proj), com os ajustes da Issue 2 |
| Nome dos scripts | `montar-projeto.sh` e `montar-projeto.ps1`, na raiz do cnpjrfb |
| Parâmetros | Padrão do starter: sem parâmetro o script não faz nada; `--tudo` / `-Tudo` executa tudo |
| Docker | Em espera |

### Arquivo de configuração

Versionado na raiz do cnpjrfb e lido pelos dois scripts (nome proposto: `montar-projeto.conf`):

```ini
# Versão do adianti-fork-framework (texto depois do "v" na tag da release)
ADIANTI_VERSAO=8.7.0.4
# Schema com PONTO no final. Exemplo: RFB.  Vazio: sem schema.
DATABASE_SCHEMA=
```

Linha que o script acrescenta no fim do `www/cnpjrfb/init.php` (só se ainda não existir; o `init.php` da tag `v8.7.0.4` não termina com `?>`):

```php
define('DATABASE_SCHEMA',''); //Informe o nome do esquema com PONTO no final. Exemplo: RFB.
```

### Parâmetros dos scripts

| Bash | PowerShell | O que faz |
| --- | --- | --- |
| `-m, --modo auto\|clone\|zip` | `-Modo` | Igual ao starter: `auto` usa `git clone` se o Git existir, senão baixa o ZIP |
| `--adianti` | `-Adianti` | Baixa o adianti-fork-framework na versão de `ADIANTI_VERSAO` e acrescenta o `DATABASE_SCHEMA` no `init.php` |
| `--updateFD5` | `-updateFD5` | Baixa a última versão do FormDin5 |
| `--cnpjfull` | `-CnpjFull` | Clona ou atualiza o CNPJ-full, cria o `.env` e o `.htaccess` |
| `--tudo` | `-Tudo` | Tudo acima |
| `-h, --help` | `Get-Help` | Ajuda |

---

## Mapa de Issues (ordem recomendada)

A etapa 0, antes de todas, é a revisão da documentação do CNPJ-full, que serve de base para a do cnpjrfb. Ela é feita no próprio CNPJ-full.

| # | Issue | Origem | Situação | Depende de |
| :---: | :--- | :--- | :--- | :---: |
| 1 | Compatibilidade com PHP 8.6 em `app/control` e `app/model/maindatabase` | Nova | Pronta | — |
| 2 | Separar o código do sistema do código do framework (`.gitignore`) | Nova | Pronta | 1 |
| 3 | Script Bash `montar-projeto.sh` | Issue 3 do plano anterior, ajustada | Pronta | 2 |
| 4 | Script PowerShell `montar-projeto.ps1` | Issue 4 do plano anterior, ajustada | Pronta | 2 |
| 5 | Atualizar para o Adianti Fork Framework 8.7.0.4 | Nova, fecha a [#67](https://github.com/bjverde/cnpjrfb/issues/67) | Pronta | 3, 4 |
| 6 | Carga inicial de teste | Issue 5 do plano anterior, ajustada | Parte em espera (Docker) | 3, 4 |
| 7 | Validação no fim do script | Issue 6 do plano anterior, ajustada | Parte em espera (Docker) | 3, 4 |
| 8 | Documentação do fluxo de um comando | Issue 7 do plano anterior, ajustada | Pronta | 3 a 7 |
| 9 | Python e PHP no Docker | Issue 1 do plano anterior | Em espera (Docker) | — |

As Issues 2, 3, 4 e 5 precisam entrar juntas ou em sequência rápida: depois da Issue 2, quem clona a `nextversion` só tem o sistema funcionando rodando o script.

A Issue 2 do plano anterior (ler o `DATABASE_SCHEMA` do `.env` do CNPJ-full) foi **descartada**: o schema passa a vir do arquivo de configuração do script.

---

## Subtarefas prontas para copiar nas Issues do GitHub

> [!TIP]
> Cada bloco abaixo contém título, labels e o corpo em Markdown pronto para copiar e colar ao criar uma nova Issue no GitHub.

---

### Issue 1 — Compatibilidade com PHP 8.6

**Título sugerido:** `PHP 8.6: corrigir incompatibilidades em app/control e app/model/maindatabase`  
**Labels sugeridas:** `php`

```markdown
## Contexto
O PHP 8.6.0 foi lançado em 19/11/2026 (https://www.php.net/supported-versions). O código do
cnpjrfb que continua versionado precisa ser compatível com ele antes da atualização para o
Adianti 8.7. Escopo: `www/cnpjrfb/app/control` e `www/cnpjrfb/app/model/maindatabase`.

Análise estática feita com o PHPCompatibility (testVersion 8.4-) nos 84 arquivos PHP dessas
pastas, mais a busca de cada item da lista de depreciações do PHP 8.6
(https://www.php.net/manual/en/migration86.deprecated.php).

## Tarefas
- [ ] Parâmetro tipado com `= null` sem `?` (depreciado no PHP 8.4): trocar `TCriteria $criteria=null`
      por `?TCriteria $criteria = null` em `selectByTCriteria` e `selectByTCriteriaCount` dos
      10 controllers e 10 DAOs de `app/control/maindatabase` (40 ocorrências).
- [ ] `fputcsv()` sem o parâmetro `$escape` (depreciado no PHP 8.4): passar o `$escape` explícito em
      `app/control/forms/SystemDatabaseExplorer.class.php`, `SystemSQLPanel.php` e
      `SystemTableList.class.php` (9 ocorrências).
- [ ] Constante `E_STRICT` (depreciada no PHP 8.4): tirar de `app/control/info/SystemModulesCheckView.php`.
- [ ] Conferir os `trim()` sem segundo parâmetro (a partir do 8.6 também removem `\f`):
      GeraGrafoController, ConfigCnpjFullPython, TipoEmpresaSituacao, TipoPorteEmpresa, Transforme.
      Nos usos atuais não muda o resultado.
- [ ] Abrir cada tela no PHP 8.6 com `error_reporting(E_ALL)` e conferir o log, para pegar o que
      a análise estática não vê (propriedade dinâmica, `null` passado a função nativa).

## Critérios de aceite
- Nenhum aviso de depreciação do PHP 8.6 nas pastas do escopo.
- Os 10 models de `app/model/maindatabase` continuam sem pontos (a análise não encontrou nenhum).
```

---

### Issue 2 — Separar o código do sistema do código do framework

**Título sugerido:** `Versionar só o código do cnpjrfb: .gitignore do framework em www/cnpjrfb`  
**Labels sugeridas:** `integracao`

```markdown
## Contexto
A partir do Adianti 8.7 o cnpjrfb versiona só o código do sistema. O Adianti, o FormDin5 e o
`vendor/` passam a ser baixados pelo `montar-projeto.sh` / `montar-projeto.ps1`, como no
adianti-starter. O `.gitignore` de `www/cnpjrfb` é o que diz ao script o que é framework
(atualizado) e o que é do sistema (preservado).

## Tarefas
- [ ] Copiar para `www/cnpjrfb/.gitignore` o `.gitignore.exemplo-proj` do adianti-fork-template:
      https://github.com/bjverde/adianti-fork-template/blob/master/template/.gitignore.exemplo-proj
- [ ] Ajustes para as decisões do cnpjrfb:
  - trocar `/app/output` por `/app/output/*` e `!/app/output/grafos/` (o git não reinclui nada
    dentro de uma pasta ignorada inteira);
  - acrescentar `/app/templates/adminbs5_v8/` (vem do framework e o arquivo não lista);
  - descomentar `/composer.json` e `/composer.lock` (vêm do framework junto com o `vendor/`);
  - acrescentar `/app/lib/menu/AdiantiMenuBuilder.php` (o do cnpjrfb só reconhece o tema
    `adminbs5_v7`; fora isso é igual ao do framework).
- [ ] Tirar do índice do git o que passou a ser ignorado: `git rm -r --cached` nesses arquivos
      (incluindo `app/templates/adminbs5_v7/`).
- [ ] Conferir que continuam versionados só os 159 arquivos do sistema (lista no
      `docs/plano_integracao.md`).

## Critérios de aceite
- `git ls-files www/cnpjrfb` mostra só o código do cnpjrfb.
- `app/output/grafos/.gitignore` continua versionado.
```

---

### Issue 3 — Script Bash `montar-projeto.sh`

**Título sugerido:** `Automação: montar-projeto.sh para montar o cnpjrfb + CNPJ-full com um comando`  
**Labels sugeridas:** `automacao`, `integracao`

```markdown
## Contexto
Script Bash (Linux, WSL, macOS, Git Bash) na raiz do cnpjrfb, baseado no `montar-projeto.sh` do
adianti-starter (mesmas funções, mensagens e política de cópia), sem a parte de skills de IA.

## Tarefas
- [ ] Criar `montar-projeto.sh` na raiz, UTF-8 sem BOM, fim de linha LF, com o cabeçalho de
      codificação, `set -euo pipefail` e `--help`.
- [ ] Padrão do starter: sem parâmetro o script não faz nada e mostra a ajuda. Parâmetros
      `--modo auto|clone|zip`, `--adianti`, `--updateFD5`, `--cnpjfull` e `--tudo`.
- [ ] Ler `montar-projeto.conf` (chave=valor): `ADIANTI_VERSAO` e `DATABASE_SCHEMA`.
- [ ] `--adianti`: baixar o adianti-fork-framework na tag `v<ADIANTI_VERSAO>`
      (`git clone --depth 1 --branch v8.7.0.4` ou `archive/refs/tags/v8.7.0.4.zip`), copiar a pasta
      `framework/` para `www/cnpjrfb` com a política do starter (atualiza o que está no `.gitignore`,
      preserva o que é versionado, copia o que é novo).
- [ ] Depois de copiar, comparar `www/cnpjrfb/lib/VERSION` com `ADIANTI_VERSAO` e parar com erro se
      forem diferentes.
- [ ] Acrescentar no fim do `www/cnpjrfb/init.php` a linha
      `define('DATABASE_SCHEMA','<valor>'); //Informe o nome do esquema com PONTO no final. Exemplo: RFB.`
      com o valor do `montar-projeto.conf`, só se a linha ainda não existir.
- [ ] `--updateFD5`: baixar a última versão do formDin5 para `www/cnpjrfb/app/lib/widget/FormDin5`
      (política Replace, como no starter).
- [ ] `--cnpjfull`: clonar `https://github.com/bjverde/CNPJ-full.git` em `www/cnpjrfb/app/CNPJ-full`
      (exatamente esse nome) se a pasta não existir; se existir e for um clone, `git pull --ff-only`.
      Nunca apagar a pasta (lá ficam o `.env` e `dados/`).
- [ ] Criar `www/cnpjrfb/app/CNPJ-full/.env` a partir do `.env.example` só se não existir. A cópia do
      exemplo já aponta para o banco de teste (`dados/teste/cnpj_teste.db`), que tem as mesmas tabelas
      dos models do cnpjrfb.
- [ ] Garantir `www/cnpjrfb/app/CNPJ-full/.htaccess` com `Require all denied` e a pasta
      `www/cnpjrfb/app/output/grafos` com permissão de escrita para o servidor web.
- [ ] Verificar se há Python 3.13 ou superior e as bibliotecas do `requirements.txt` do CNPJ-full;
      se faltar algo, mostrar o comando para instalar (o script não cria venv nesta fase).
- [ ] Resumo final com o que foi feito e o tempo gasto.

## Critérios de aceite
- Numa máquina com Git e Python, clonar o cnpjrfb e rodar `./montar-projeto.sh --tudo` deixa o
  sistema web e o CNPJ-full prontos, sem passo manual.
- O script pode rodar de novo sem quebrar nada nem sobrescrever o `.env`.
```

---

### Issue 4 — Script PowerShell `montar-projeto.ps1`

**Título sugerido:** `Automação: montar-projeto.ps1 para montar o cnpjrfb + CNPJ-full com um comando no Windows`  
**Labels sugeridas:** `automacao`, `windows`, `integracao`

```markdown
## Contexto
Versão PowerShell do `montar-projeto.sh`, com as mesmas opções e o mesmo resultado, baseada no
`montar-projeto.ps1` do adianti-starter. Compatível com Windows PowerShell 5.1 e PowerShell 7+.

## Tarefas
- [ ] Criar `montar-projeto.ps1` na raiz, UTF-8 com BOM, fim de linha CRLF, com o cabeçalho de
      codificação e comentários de ajuda (`Get-Help .\montar-projeto.ps1`).
- [ ] Parâmetros `-Modo auto|clone|zip`, `-Adianti`, `-updateFD5`, `-CnpjFull` e `-Tudo`; sem
      parâmetro o script não faz nada e mostra a ajuda.
- [ ] Mesmas etapas da Issue 3: ler o `montar-projeto.conf`, baixar o framework na versão fixa,
      conferir o `lib\VERSION`, acrescentar o `DATABASE_SCHEMA` no `init.php`, baixar o FormDin5,
      clonar ou atualizar o CNPJ-full em `www\cnpjrfb\app\CNPJ-full` (respeitando o nome exato
      `CNPJ-full`), criar o `.env` e o `.htaccess`, verificar o Python.
- [ ] Gravar os arquivos que o script cria ou altera (`.env`, linha do `init.php`, `.htaccess`) em
      UTF-8 sem BOM e LF, para funcionarem também em Linux.

## Critérios de aceite
- Num Windows com Git e Python, `.\montar-projeto.ps1 -Tudo` monta o ambiente do zero.
- O resultado é o mesmo do `montar-projeto.sh --tudo`.
```

---

### Issue 5 — Atualizar para o Adianti Fork Framework 8.7.0.4

**Título sugerido:** `Update para Adianti Fork FrameWork 8.7.0.4 usando o montar-projeto`  
**Labels sugeridas:** `adianti`

```markdown
## Contexto
Fecha a #67. Diferente das atualizações anteriores (#54, #49, #41): o código do Adianti não é
mais versionado. A atualização é feita rodando o `montar-projeto` (Issues 3 e 4) com
`ADIANTI_VERSAO=8.7.0.4`.

## Tarefas
- [ ] Rodar `./montar-projeto.sh --tudo` e conferir `www/cnpjrfb/lib/VERSION` = `8.7.0.4`.
- [ ] Trocar a chave `theme` do `app/config/application.php` para `adminbs5_v8` (única mudança nesse
      arquivo agora; o resto será revisado à mão depois).
- [ ] Conferir as telas próprias que têm nome parecido com as do framework
      (`app/control/forms/System*`, `app/control/info/System*`).
- [ ] Abrir todas as telas do menu e testar consulta de empresa, sócio, estabelecimento e o grafo
      com o banco de teste do CNPJ-full.

## Critérios de aceite
- O sistema abre com o tema `adminbs5_v8` e todas as telas do `menu.xml` funcionam no Adianti 8.7.0.4.
```

---

### Issue 6 — Carga inicial de teste

**Título sugerido:** `Automação: banco de teste pronto ao final do montar-projeto`  
**Labels sugeridas:** `automacao`, `carga`, `integracao`

```markdown
## Contexto
Além de montar os arquivos, o script deve deixar o sistema com dados para testar: o banco de teste
do CNPJ-full (dados fictícios).

## Tarefas
- [ ] SQLite (padrão): validar que `www/cnpjrfb/app/CNPJ-full/dados/teste/cnpj_teste.db` existe e que
      o `.env` aponta para ele.
- [ ] Em espera (Docker): gerar os ZIPs de teste e carregar no PostgreSQL com
      `cnpj_full/carga.py <zips> postgres --dir`.
- [ ] Em espera (Docker): carga completa da RFB (`download.py` + `carga.py`), com aviso de espaço
      em disco e tempo.

## Critérios de aceite
- Depois do `--tudo`, as telas de consulta e o grafo mostram os dados de teste.
```

---

### Issue 7 — Validação no fim do script

**Título sugerido:** `Testes: validar o ambiente ao final do montar-projeto`  
**Labels sugeridas:** `testes`, `automacao`, `seguranca`

```markdown
## Contexto
Ao final do `montar-projeto.sh` / `montar-projeto.ps1`, conferir se tudo ficou montado, com um
resumo verde/vermelho e código de saída diferente de zero em caso de falha.

## Tarefas
- [ ] `www/cnpjrfb/lib/VERSION` igual a `ADIANTI_VERSAO`.
- [ ] Linha do `DATABASE_SCHEMA` presente uma única vez no `init.php`.
- [ ] CNPJ-full presente em `www/cnpjrfb/app/CNPJ-full`, com `.env` e `.htaccess`.
- [ ] Python 3.13 ou superior e importação das bibliotecas do `requirements.txt`.
- [ ] Gerar o grafo de um CNPJ do banco de teste (`consulta.py cnpj 10000001000190 ...`) e conferir
      o `grafo.html` em `app/output/grafos`.
- [ ] Opcional, com a URL do sistema informada: página inicial com HTTP 200 e
      `app/CNPJ-full/.env` com HTTP 403.
- [ ] Em espera (Docker): estado dos containers e testes dentro do container.

## Critérios de aceite
- Qualquer falha na montagem aparece no fim do script.
```

---

### Issue 8 — Documentação do fluxo de um comando

**Título sugerido:** `Docs: documentar o montar-projeto e o que deixou de ser versionado`  
**Labels sugeridas:** `documentacao`

```markdown
## Contexto
Depois das Issues 1 a 7, a documentação do cnpjrfb precisa mostrar o fluxo de um comando, seguindo
o padrão da documentação revisada do CNPJ-full.

## Tarefas
- [ ] `README.md`: início rápido com `./montar-projeto.sh --tudo` e `.\montar-projeto.ps1 -Tudo`.
- [ ] `docs/instalacao.md`: explicar que `lib/`, `vendor/`, FormDin5 e o tema vêm do script, e que
      o cnpjrfb versiona só o código do sistema; corrigir o requisito mínimo de PHP.
- [ ] `docs/desenvolvimento.md`: como atualizar a versão do Adianti (trocar `ADIANTI_VERSAO` no
      `montar-projeto.conf` e rodar o script).
- [ ] `docs/arquitetura.md`: atualizar a tabela "O que já existe e o que falta".
- [ ] `docs/sumario.md`: conferir os links.

## Critérios de aceite
- Um usuário novo consegue seguir o `README.md` do zero e montar o ambiente.
```

---

### Issue 9 — Python e PHP no Docker (em espera)

**Título sugerido:** `Docker: Python do CNPJ-full e versão do PHP no container`  
**Labels sugeridas:** `docker`, `python`, `integracao`

> [!NOTE]
> Em espera. Antes é preciso definir como o CNPJ-full terá o Python e os caminhos dentro do container. Relacionada à [#59](https://github.com/bjverde/cnpjrfb/issues/59).

```markdown
## Contexto
O `debian13_apache_php85_pgsql.Dockerfile` instala `python3`, `python3-venv` e `python3-pip`, mas
não cria o ambiente virtual nem instala as bibliotecas do CNPJ-full. A imagem usa PHP 8.5; o
PHP 8.6 já foi lançado.

## Tarefas
- [ ] Definir onde fica o Python do CNPJ-full no container e como o PHP o encontra.
- [ ] Criar o venv e instalar o `requirements.txt` do CNPJ-full (pandas, numpy, numexpr, networkx,
      python-dotenv, psycopg[binary]) + pytest.
- [ ] Decidir se a imagem passa para PHP 8.6.
- [ ] Opção `--docker` / `-Docker` no `montar-projeto`: subir os containers, esperar o PostgreSQL
      e rodar as partes em espera das Issues 6 e 7.

## Critérios de aceite
- Dentro do container, `download.py`, `carga.py`, `consulta.py` e `pytest` rodam sem passo manual.
```
