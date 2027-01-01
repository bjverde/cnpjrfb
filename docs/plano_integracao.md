[← Voltar ao README](../README.md) | [Sumário da documentação](sumario.md)

# Plano de integração automatizada: cnpjrfb + CNPJ-full

Este documento propõe a integração completa entre o **[cnpjrfb](https://github.com/bjverde/cnpjrfb)** (sistema web em PHP / Adianti + Docker) e o **[CNPJ-full](https://github.com/bjverde/CNPJ-full)** (download, carga e grafo em Python), permitindo montar e subir todo o ambiente com a execução de **um único script** em **Bash** (Linux / WSL / macOS) ou **PowerShell** (Windows).

As etapas abaixo estão organizadas em **subtarefas independentes**, já formatadas para serem copiadas e coladas diretamente como **Issues no GitHub**.

---

## Visão geral da proposta

Hoje a integração entre os dois projetos já tem a base arquitetural pronta ([Arquitetura](arquitetura.md)), mas exige vários passos manuais (clonar o `CNPJ-full` na pasta certa com o nome exato, criar e editar o `.env`, ajustar `DATABASE_SCHEMA`, construir o Docker, instalar bibliotecas Python no venv do container, ajustar permissões e testar).

Com os scripts **`scripts/setup.sh`** (Bash) e **`scripts/setup.ps1`** (PowerShell), todo esse processo passa a ser automatizado e repetível:

```mermaid
flowchart TD
    A["Executar setup.sh ou setup.ps1"] --> B["1. Validar pré-requisitos<br/>(Git, Docker, Docker Compose)"]
    B --> C["2. Clonar ou atualizar CNPJ-full<br/>em www/cnpjrfb/app/CNPJ-full"]
    C --> D["3. Gerar/atualizar .env único<br/>(SQLite teste ou PostgreSQL Docker)"]
    D --> E["4. Atualizar/buildar imagem Docker<br/>(PHP 8.5 + Python 3.13 + venv)"]
    E --> F["5. Subir containers e aguardar<br/>healthcheck do PostgreSQL"]
    F --> G["6. Garantir dependências Python,<br/>.htaccess e permissões de grafos"]
    G --> H{"7. Carga inicial?"}
    H -- "teste" --> I["Validar SQLite teste ou<br/>carregar amostra no PostgreSQL"]
    H -- "completa" --> J["Executar download.py + carga.py<br/>da base real da RFB"]
    H -- "nenhuma" --> K["8. Smoke tests do ambiente<br/>(HTTP, Python, pytest, grafo, .env 403)"]
    I --> K
    J --> K
```

### Interface prevista para os scripts

Os dois scripts devem oferecer as mesmas opções (com padrões seguros para começar rápido):

| Opção (Bash) | Opção (PowerShell) | Padrão | Descrição |
| :--- | :--- | :--- | :--- |
| `--banco sqlite\|postgres` | `-Banco sqlite\|postgres` | `sqlite` | Banco configurado no `.env` (`sqlite` usa o banco de teste; `postgres` conecta no container `database`). |
| `--carga nenhuma\|teste\|completa` | `-Carga nenhuma\|teste\|completa` | `teste` | `teste`: garante dados fictícios prontos; `completa`: executa `download.py` + `carga.py` da RFB; `nenhuma`: só sobe a infraestrutura. |
| `--atualizar` | `-Atualizar` | desativado | Faz `git pull` no `CNPJ-full`, atualiza dependências do `requirements.txt` e reconstrói a imagem Docker (`--build`). |
| `--sem-testes` | `-SemTestes` | desativado | Pula a etapa final de validação automática (smoke tests). |

### Diagnóstico do estado atual (lacunas que o plano resolve)

1. **`Dockerfile` sem o venv Python criado:** o [`debian13_apache_php85_pgsql.Dockerfile`](../debian13_apache_php85_pgsql.Dockerfile) já comenta sobre o `/opt/cnpj-full-venv` no `PATH`, mas atualmente executa apenas `apt-get install python3 python3-venv python3-pip` (falta criar o venv, instalar `requirements.txt` + `pytest` e exportar o `PATH`).
2. **`DATABASE_SCHEMA` fixo em `init.php`:** o [`www/cnpjrfb/init.php`](../www/cnpjrfb/init.php) define `DATABASE_SCHEMA` como `''` fixo; ao usar PostgreSQL (`dados_rfb`), o usuário precisa editar esse arquivo manualmente mesmo já tendo `CNPJ_DB_SCHEMA=dados_rfb` no `.env`.
3. **Novo `.env.example` do `CNPJ-full`:** o `CNPJ-full` separou o `.env.example` em bloco de consultas (`CNPJ_DB_ARQUIVO`) e blocos de carga em SGBD (`CNPJ_DB_TIPO`, `CNPJ_DB_HOST`, etc.). O setup e o `ConfigCnpjFullPython` precisam lidar bem com os dois modos.
4. **Inconsistências menores na documentação:** `init.php` exige PHP `>= 8.4.0`, enquanto partes do `README.md` e `docs/instalacao.md` ainda citam PHP 8.1; `docs/docker.md` referencia um `../docs/commands.md` inexistente.

---

## Mapa de Issues (ordem recomendada)

| # | Issue | Labels sugeridas | Depende de |
| :---: | :--- | :--- | :---: |
| 1 | Completar ambiente Python (`/opt/cnpj-full-venv`) no `Dockerfile` | `docker`, `python`, `integracao` | — |
| 2 | Ler `DATABASE_SCHEMA` a partir do `.env` e validar compatibilidade com o novo `.env.example` | `php`, `integracao`, `banco-de-dados` | — |
| 3 | Criar script Bash (`scripts/setup.sh`) para montagem completa no Linux / WSL / macOS | `automacao`, `docker`, `integracao` | #1, #2 |
| 4 | Criar script PowerShell (`scripts/setup.ps1`) para montagem completa no Windows | `automacao`, `windows`, `docker`, `integracao` | #1, #2 |
| 5 | Automatizar fluxo de carga inicial (banco de teste e base completa da RFB) nos scripts | `automacao`, `carga`, `integracao` | #3, #4 |
| 6 | Adicionar validação pós-setup (smoke tests do ambiente integrado) | `testes`, `automacao`, `seguranca` | #3, #4 |
| 7 | Atualizar documentação do `cnpjrfb` para o fluxo unificado com os scripts de setup | `documentacao` | #3, #4, #5, #6 |

---

## Subtarefas prontas para copiar nas Issues do GitHub

> [!TIP]
> Cada bloco abaixo contém título, labels e o corpo em Markdown pronto para copiar e colar ao criar uma nova Issue no GitHub.

---

### Issue 1 — Completar ambiente Python (`/opt/cnpj-full-venv`) no Dockerfile

**Título sugerido:** `Docker: criar venv /opt/cnpj-full-venv com dependências do CNPJ-full no Dockerfile`  
**Labels sugeridas:** `docker`, `python`, `integracao`

```markdown
## Contexto
O arquivo `debian13_apache_php85_pgsql.Dockerfile` já instala `python3`, `python3-venv` e `python3-pip`, e documenta nos comentários o uso do ambiente virtual `/opt/cnpj-full-venv` no `PATH` (por conta da PEP 668 no Debian 13). Porém, a criação do venv, a instalação das bibliotecas do `CNPJ-full` e a exportação do `PATH` ainda não estão sendo executadas no build da imagem.

## Tarefas
- [ ] Criar o ambiente virtual `/opt/cnpj-full-venv` durante o build do `debian13_apache_php85_pgsql.Dockerfile`.
- [ ] Instalar no venv as dependências do `CNPJ-full`: `pandas`, `numpy`, `numexpr`, `networkx`, `python-dotenv`, `psycopg[binary]` e `pytest`.
- [ ] Adicionar `/opt/cnpj-full-venv/bin` ao `ENV PATH` da imagem (e garantir que o Apache/PHP também enxergue esse `PATH` ao chamar `python3`).
- [ ] Garantir permissão de leitura/execução no `/opt/cnpj-full-venv` para o usuário `www-data`.
- [ ] Testar o build completo (`docker compose build`) e validar dentro do container:
  - `python3 --version` (Python 3.13.x vindo de `/opt/cnpj-full-venv/bin/python3`)
  - `python3 -c "import pandas, numpy, numexpr, networkx, dotenv, psycopg; print('OK')"`
  - execução via PHP (`php -r "echo shell_exec('which python3');"`).

## Critérios de aceite
- Subir o container `apache_php` permite executar `cnpj_full/download.py`, `cnpj_full/carga.py`, `cnpj_full/consulta.py` e `pytest` sem precisar ativar venv manualmente nem instalar pacotes fora do build.
- A tela de geração de grafo no PHP consegue invocar `python3` com todas as dependências disponíveis.
```

---

### Issue 2 — Alinhar `DATABASE_SCHEMA` e leitura do `.env` entre `cnpjrfb` e `CNPJ-full`

**Título sugerido:** `Integrar DATABASE_SCHEMA ao .env do CNPJ-full e alinhar leitura do novo .env.example`  
**Labels sugeridas:** `php`, `integracao`, `banco-de-dados`

```markdown
## Contexto
O `CNPJ-full` revisou o `.env.example` separando as variáveis de consulta SQLite (`CNPJ_DB_ARQUIVO`) e de carga em SGBD (`CNPJ_DB_TIPO`, `CNPJ_DB_HOST`, `CNPJ_DB_SCHEMA`, etc.).
Além disso, no `cnpjrfb`, o arquivo `www/cnpjrfb/init.php` ainda define `DATABASE_SCHEMA` como valor fixo (`''`), obrigando o usuário a editar o arquivo PHP manualmente ao usar PostgreSQL (`dados_rfb.`).

## Tarefas
- [ ] Revisar `ConfigCnpjFullPython.class.php` para garantir compatibilidade com o `.env.example` atualizado do `CNPJ-full`.
- [ ] Adicionar método auxiliar em `ConfigCnpjFullPython` (ex.: `getDatabaseSchema()`) que retorna `''` para SQLite/MySQL e `<CNPJ_DB_SCHEMA>.` para PostgreSQL/SQL Server/Oracle quando `CNPJ_DB_SCHEMA` estiver definido.
- [ ] Atualizar `www/cnpjrfb/init.php` para definir `DATABASE_SCHEMA` automaticamente a partir do `.env` (com fallback seguro para `''` caso o `.env` ainda não exista).
- [ ] Verificar se todas as telas que ainda usam conexão antiga (`cnpj_full`) foram migradas ou estão compatíveis com `maindatabase`.
- [ ] Validar os dois cenários no navegador:
  - `.env` apontando para SQLite (`dados/teste/cnpj_teste.db`)
  - `.env` apontando para PostgreSQL (`CNPJ_DB_TIPO=postgres`, `CNPJ_DB_SCHEMA=dados_rfb`).

## Critérios de aceite
- Trocar entre SQLite e PostgreSQL exige alteração apenas no `.env` do `CNPJ-full`, sem editar código PHP (`init.php` ou `maindatabase.php`).
- Sem o `.env`, a mensagem de erro continua clara e orientativa.
```

---

### Issue 3 — Criar script Bash (`scripts/setup.sh`) para Linux / WSL / macOS

**Título sugerido:** `Automação: criar script Bash (scripts/setup.sh) para montar todo o ambiente integrado`  
**Labels sugeridas:** `automacao`, `docker`, `integracao`

```markdown
## Contexto
Precisamos de um script único em Bash (`scripts/setup.sh`) que monte e atualize todo o ambiente integrado (`cnpjrfb` + `CNPJ-full` + Docker) em Linux, WSL 2 e macOS, evitando configuração manual sujeita a erro.

## Tarefas
- [ ] Criar `scripts/setup.sh` com `set -euo pipefail`, ajuda (`--help`) e saída legível por etapas.
- [ ] Validar pré-requisitos instalados e ativos: `git`, `docker` e `docker compose` (suportando `docker compose` v2).
- [ ] Clonar `https://github.com/bjverde/CNPJ-full.git` em `www/cnpjrfb/app/CNPJ-full` caso a pasta não exista; se já existir e `--atualizar` for informado, executar `git pull --ff-only`.
- [ ] Criar `www/cnpjrfb/app/CNPJ-full/.env` a partir de `.env.example` (sem sobrescrever `.env` já customizado, salvo se solicitado) de acordo com `--banco sqlite|postgres`:
  - `sqlite` (padrão): ativa `CNPJ_DB_ARQUIVO=dados/teste/cnpj_teste.db`.
  - `postgres`: configura `CNPJ_DB_TIPO=postgres`, `CNPJ_DB_HOST=database`, `CNPJ_DB_PORTA=5432`, `CNPJ_DB_NOME=dados_rfb`, `CNPJ_DB_USUARIO=postgres`, `CNPJ_DB_SENHA=postgres`, `CNPJ_DB_SCHEMA=dados_rfb` (mantendo `CNPJ_DB_ARQUIVO` para o grafo).
- [ ] Garantir o arquivo `www/cnpjrfb/app/CNPJ-full/.htaccess` com `Require all denied`.
- [ ] Garantir a existência e permissões de escrita em `www/cnpjrfb/app/output/grafos` e `logs/`.
- [ ] Construir/atualizar e subir os containers (`docker compose up -d --build` na primeira vez ou com `--atualizar`, e `docker compose up -d` nas execuções seguintes).
- [ ] Aguardar o container `database` ficar `healthy` antes de prosseguir.
- [ ] Sincronizar dependências Python do `CNPJ-full` dentro do container (`pip install -r /var/www/html/cnpjrfb/app/CNPJ-full/requirements.txt`) caso o `requirements.txt` tenha novidades.
- [ ] Exibir resumo final com URLs (`http://localhost/cnpjrfb`, `http://localhost:8080` pgAdmin) e próximos passos.

## Critérios de aceite
- Em uma máquina limpa com Git e Docker, clonar o `cnpjrfb` e rodar `./scripts/setup.sh` deixa o sistema web e o `CNPJ-full` prontos para uso sem intervenção manual.
- O script é idempotente: pode ser executado mais de uma vez sem quebrar o ambiente nem sobrescrever configurações existentes sem aviso.
```

---

### Issue 4 — Criar script PowerShell (`scripts/setup.ps1`) para Windows

**Título sugerido:** `Automação: criar script PowerShell (scripts/setup.ps1) para montar todo o ambiente integrado no Windows`  
**Labels sugeridas:** `automacao`, `windows`, `docker`, `integracao`

```markdown
## Contexto
Para desenvolvedores e usuários em Windows (PowerShell 5.1+ / PowerShell 7+), precisamos de um script nativo `scripts/setup.ps1` com paridade funcional em relação ao `scripts/setup.sh`.

## Tarefas
- [ ] Criar `scripts/setup.ps1` compatível com Windows PowerShell 5.1 e PowerShell 7+, com parâmetros nomeados (`-Banco`, `-Carga`, `-Atualizar`, `-SemTestes`, `-ForcarEnv`) e comentários de ajuda (`Get-Help .\scripts\setup.ps1`).
- [ ] Validar pré-requisitos: `git`, `docker`, `docker compose` e se o daemon do Docker Desktop está em execução (com mensagem clara se estiver parado).
- [ ] Clonar `https://github.com/bjverde/CNPJ-full.git` em `www\cnpjrfb\app\CNPJ-full` (respeitando o casing exato `CNPJ-full`) ou atualizar com `git pull --ff-only` quando `-Atualizar` for passado.
- [ ] Gerar `www\cnpjrfb\app\CNPJ-full\.env` em UTF-8 sem BOM e com quebra de linha `LF` (para compatibilidade total dentro do container Linux), respeitando `-Banco sqlite|postgres`.
- [ ] Garantir `www\cnpjrfb\app\CNPJ-full\.htaccess` (`Require all denied`) e a pasta `www\cnpjrfb\app\output\grafos`.
- [ ] Executar `docker compose up -d` (com `--build` na primeira vez ou com `-Atualizar`) e aguardar o container `database` ficar `healthy`.
- [ ] Sincronizar dependências do `requirements.txt` dentro do container `apache_php` (nunca criar `.venv` Windows dentro do volume para uso no Docker).
- [ ] Garantir permissões dentro do container para `www-data` em `/var/www/html/cnpjrfb/app/output/grafos`.
- [ ] Exibir resumo final com URLs de acesso e comandos úteis.

## Critérios de aceite
- Em um Windows com Git e Docker Desktop rodando, executar `.\scripts\setup.ps1` monta o ambiente inteiro do zero sem passos manuais.
- O `.env` gerado no Windows funciona tanto no PHP quanto no Python dentro do container Linux (sem erro de `\r` / CRLF).
```

---

### Issue 5 — Automatizar fluxo de carga inicial (teste e base real da RFB) nos scripts

**Título sugerido:** `Automação: integrar opções de carga inicial (teste e base completa da RFB) em setup.sh e setup.ps1`  
**Labels sugeridas:** `automacao`, `carga`, `integracao`

```markdown
## Contexto
Além de subir o ambiente, o objetivo da integração é permitir que o mesmo script já deixe o banco populado — seja com a base fictícia de teste (para validar tudo em poucos segundos) ou disparando o download e a carga completa da Receita Federal pelo `CNPJ-full`.

## Tarefas
- [ ] Implementar o modo `--carga teste` / `-Carga teste`:
  - Quando `--banco sqlite`: validar que `www/cnpjrfb/app/CNPJ-full/dados/teste/cnpj_teste.db` existe e está íntegro.
  - Quando `--banco postgres`: gerar os ZIPs de teste (`dados/teste/gerar_banco_teste.py --zips dados/teste/zips`) e executar `cnpj_full/carga.py dados/teste/zips postgres --dir` dentro do container `apache_php`, populando o schema `dados_rfb` no PostgreSQL do Docker.
- [ ] Implementar o modo `--carga completa` / `-Carga completa`:
  - Exibir aviso de espaço em disco (~50 GB livres) e tempo estimado (horas), pedindo confirmação (ou aceitando flag `--sim` / `-Sim` para modo não interativo).
  - Executar `python3 cnpj_full/download.py` dentro do container `apache_php`.
  - Identificar a competência baixada (`dados/AAAA-MM`) e executar `python3 cnpj_full/carga.py dados/<AAAA-MM> <sqlite|postgres> ... --dir`.
  - Registrar logs da carga em `logs/carga_setup.log`.
- [ ] Implementar o modo `--carga nenhuma` / `-Carga nenhuma` para apenas subir a infraestrutura sem tocar nos dados.
- [ ] (Opcional) Adicionar flag para aplicar o script de chaves estrangeiras (`docs/modelo_banco/postgresql/modelo_postgres_fk.sql`) ao final da carga no PostgreSQL.

## Critérios de aceite
- `./scripts/setup.sh --banco postgres --carga teste` (e equivalente `.ps1`) deixa o PostgreSQL populado com os dados fictícios e consultáveis imediatamente no sistema web.
- `./scripts/setup.sh --banco postgres --carga completa` executa download + carga de forma rastreável e retomável.
```

---

### Issue 6 — Validação automatizada pós-setup (smoke tests)

**Título sugerido:** `Testes: adicionar validação automática pós-setup do ambiente integrado`  
**Labels sugeridas:** `testes`, `automacao`, `seguranca`

```markdown
## Contexto
Para ter certeza de que o script montou tudo corretamente (containers, PHP, Python, banco, grafo e proteção do `.env`), precisamos de uma rotina de verificação automática executada ao final do `setup.sh` e `setup.ps1` (também executável separadamente).

## Tarefas
- [ ] Verificar status dos containers (`database` healthy, `apache_php` running, `pgadmin` running).
- [ ] Validar ambiente Python dentro do `apache_php`:
  - `python3 --version` >= 3.13
  - importação das bibliotecas (`pandas`, `numpy`, `numexpr`, `networkx`, `dotenv`, `psycopg`)
  - execução da suíte de testes do `CNPJ-full` (`python3 -m pytest -q`).
- [ ] Validar geração de grafo via CLI dentro do container (`consulta.py cnpj 10000001000190 ... --viz`) conferindo a criação do `grafo.html`.
- [ ] Validar resposta HTTP do sistema web:
  - `http://localhost/cnpjrfb/` responde HTTP `200` sem erro fatal de PHP ou exceção de banco.
  - `http://localhost/cnpjrfb/app/CNPJ-full/.env` responde HTTP `403` (confirmando que o `.htaccess` está bloqueando a exposição de credenciais).
- [ ] Exibir checklist final verde/vermelho com o resultado de cada verificação e retornar código de saída diferente de zero em caso de falha.

## Critérios de aceite
- Qualquer quebra na integração (container caído, biblioteca faltando, `.env` exposto ou erro de conexão com o banco) é detectada imediatamente ao final do setup.
```

---

### Issue 7 — Atualizar documentação do projeto para o fluxo unificado

**Título sugerido:** `Docs: documentar scripts de setup (Bash e PowerShell) e corrigir divergências na documentação`  
**Labels sugeridas:** `documentacao`

```markdown
## Contexto
Após a implementação dos scripts `scripts/setup.sh` e `scripts/setup.ps1`, a documentação do `cnpjrfb` precisa refletir o novo fluxo automatizado e corrigir pequenas divergências atuais.

## Tarefas
- [ ] Atualizar `README.md` destacando na seção **Início rápido** como subir todo o ambiente com `./scripts/setup.sh` (Linux/WSL/macOS) ou `.\scripts\setup.ps1` (Windows).
- [ ] Atualizar `docs/docker.md`:
  - documentar o uso dos scripts de setup;
  - corrigir o link quebrado no final (`../docs/commands.md`) e os caminhos relativos na seção de configuração;
  - alinhar o texto sobre o número de serviços no `docker-compose.yml` (são 3 serviços: `database`, `pgadmin` e `apache_php`).
- [ ] Atualizar `README.md` e `docs/instalacao.md` alinhando o requisito mínimo do PHP para **8.4 ou superior** (conforme `www/cnpjrfb/init.php`).
- [ ] Atualizar a tabela "O que já existe e o que falta" em `docs/arquitetura.md` conforme as issues forem concluídas.
- [ ] Conferir se todos os links em `docs/sumario.md` estão atualizados.

## Critérios de aceite
- Um novo usuário consegue seguir o `README.md` do zero e montar o ambiente integrado sem encontrar links quebrados ou instruções desatualizadas.
```
