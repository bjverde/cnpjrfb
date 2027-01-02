[← Voltar ao README](../README.md) | [Sumário da documentação](sumario.md)

# Instalação do sistema web

O sistema web fica em `www/cnpjrfb`. O repositório versiona só o código do cnpjrfb: o Adianti Framework, o FormDin 5 e o CNPJ-full são baixados pelo `montar-projeto` (passo 2). Ele já deixa o sistema rodando com o banco de teste do CNPJ-full (dados fictícios); para a base completa basta apontá-lo para o banco onde a [carga](carga.md) foi feita.

## 1. Requisitos

* PHP 8.4 ou superior (exigido pelo Adianti 8.7; testado no PHP 8.6).
* Extensões do PHP: `pdo`, `mbstring`, `pdo_sqlite` (o log do sistema usa SQLite) e o driver do banco com a base completa:

| Banco | Extensão PDO |
| --- | --- |
| MySQL / MariaDB | `pdo_mysql` |
| PostgreSQL | `pdo_pgsql` |
| SQLite | `pdo_sqlite` |
| SQL Server | `pdo_sqlsrv` (driver da Microsoft) |
| Oracle | `pdo_oci` (precisa do Oracle Instant Client; no PHP 8.4 ou superior vem do PECL) |

* Um servidor web. Pode ser Apache, Nginx ou, para testes, o servidor embutido do PHP (`php -S`).
* As outras configurações do PHP são as do [Adianti Framework](https://www.adianti.com.br/framework-quickstart).
* Git, para baixar o Adianti, o FormDin 5 e o CNPJ-full. Sem Git, o `montar-projeto` baixa os arquivos em ZIP.
* Python 3.13 ou superior com as bibliotecas do CNPJ-full, para o grafo (passo 4).

Para ver se falta alguma extensão, abra o menu **Ajuda > Ver módulos** do sistema.

## 2. Montar o ambiente

Na raiz do projeto, rode o `montar-projeto` com `--tudo` (Bash) ou `-Tudo` (PowerShell):

```bash
./montar-projeto.sh --tudo       # Linux, Mac ou Git Bash no Windows
```

```powershell
.\montar-projeto.ps1 -Tudo        # Windows PowerShell 5.1 ou PowerShell 7
```

Sem parâmetro, o script não faz nada e mostra a ajuda. Cada parte pode ser rodada sozinha:

| Bash | PowerShell | O que faz |
| --- | --- | --- |
| `--adianti` | `-Adianti` | Baixa o [adianti-fork-framework](https://github.com/bjverde/adianti-fork-framework) na versão de `ADIANTI_VERSAO` do `montar-projeto.conf` para `www/cnpjrfb`, confere o `lib/VERSION` e acrescenta o `DATABASE_SCHEMA` no fim do `init.php`. |
| `--updateFD5` | `-updateFD5` | Baixa a última versão do [FormDin 5](https://github.com/bjverde/formDin5) para `app/lib/widget/FormDin5`. |
| `--cnpjfull` | `-CnpjFull` | Clona o [CNPJ-full](https://github.com/bjverde/CNPJ-full) em `www/CNPJ-full` (ou faz `git pull` se já existir; migra automaticamente de `www/cnpjrfb/app/CNPJ-full`), cria o `.env` a partir do `.env.example` e o `.htaccess` que bloqueia a pasta. |
| `--tudo` | `-Tudo` | As três partes acima. |
| `--modo auto\|clone\|zip` | `-Modo auto\|clone\|zip` | Como baixar: `clone` usa o Git, `zip` baixa os arquivos do GitHub; `auto` (padrão) usa o Git se ele estiver instalado. |
| `--url <url>` | `-Url <url>` | Opcional: endereço do sistema (ex.: `http://localhost/cnpjrfb`) para conferir se a página inicial responde e se o `.env` do CNPJ-full está bloqueado. |

No fim, o script confere o ambiente (versão do Adianti, `init.php`, CNPJ-full, `.env`, banco de teste, Python e bibliotecas, e gera o grafo de um CNPJ do banco de teste). Qualquer falha aparece em vermelho e o script termina com código de saída diferente de zero.

Em `www/cnpjrfb`, os arquivos listados no `www/cnpjrfb/.gitignore` são do framework e são atualizados pelo script; os outros são do cnpjrfb e são preservados. O script pode ser rodado de novo para atualizar: o `.env` e os dados do CNPJ-full não são apagados.

Para usar o sistema num servidor web:

1. Use a pasta `www/cnpjrfb` como raiz do site, ou copie o conteúdo dela para uma pasta `cnpjrfb` no servidor.
2. Dê ao usuário do servidor web permissão de escrita na pasta. No Debian/Ubuntu com Apache:
   ```bash
   sudo chown -R www-data:www-data /var/www/html/cnpjrfb
   ```
3. Abra `http://<servidor>/cnpjrfb` no navegador. Com o banco de teste, os menus **Tabelas** e **Tabelas Apoio** já mostram dados.

Para testar sem Apache:

```bash
cd www/cnpjrfb
php -S localhost:8080
```

## 3. Configurar o banco

A conexão vem do **`.env` do CNPJ-full**, o mesmo arquivo que o Python usa, para a configuração do banco ficar num lugar só. O `www/cnpjrfb/app/config/maindatabase.php` procura esse arquivo na pasta informada em `app/config/application.php` > `'cnpj_full'` > `'path'` (padrão `../CNPJ-full`, relativo a `www/cnpjrfb`). Detalhes em [Arquitetura](arquitetura.md#conexão-única-o-php-lendo-o-env-do-python).

* **O `.env` é obrigatório.** Sem ele, as telas mostram o erro com o caminho onde o arquivo era esperado.
* **Para usar o SQLite que já vem no projeto** (`app/database/cnpjrfb.db`), o `.env` precisa só de:

```ini
CNPJ_DB_TIPO=sqlite
CNPJ_DB_ARQUIVO=../cnpjrfb/app/database/cnpjrfb.db
```

* **Com outro banco**: crie o `.env` a partir do `.env.example` do CNPJ-full e preencha o bloco do banco. Exemplo para PostgreSQL:

```ini
CNPJ_DB_TIPO=postgres
CNPJ_DB_HOST=127.0.0.1
CNPJ_DB_PORTA=5432
CNPJ_DB_NOME=dados_rfb
CNPJ_DB_USUARIO=dados_rfb
CNPJ_DB_SENHA=troque_esta_senha
CNPJ_DB_SCHEMA=dados_rfb
```

| `CNPJ_DB_TIPO` | Banco | O que vai em `CNPJ_DB_NOME` |
| --- | --- | --- |
| `mysql` | MySQL / MariaDB | nome do banco (`dados_rfb`, se usou o `modelo_mysql.sql`) |
| `postgres` | PostgreSQL | nome do banco |
| `sqlite` | SQLite | não usa: o arquivo vai em `CNPJ_DB_ARQUIVO` (relativo à pasta do CNPJ-full, ou absoluto) |
| `sqlserver` | SQL Server | nome do banco |
| `oracle` | Oracle | nome do serviço (ex.: `XEPDB1`) |

> [!WARNING]
> O `.env.example` do CNPJ-full já traz `CNPJ_DB_ARQUIVO=dados/teste/cnpj_teste.db` (dados fictícios). Se o `.env` for só uma cópia do exemplo, o sistema web também passa a usar esse banco de teste.

O sistema lê as tabelas sem schema. Se elas estiverem num schema que não é o padrão da conexão, informe o schema com ponto no final em `DATABASE_SCHEMA` no `montar-projeto.conf` e rode `./montar-projeto.sh --adianti` (ou `.\montar-projeto.ps1 -Adianti`). O script grava a linha no fim do `www/cnpjrfb/init.php`, que vem do framework:

```ini
DATABASE_SCHEMA=dados_rfb.
```

Se o `init.php` já tiver a linha, o script não mexe nela: troque o valor direto no arquivo, ou apague a linha e rode o script de novo.

| Banco | `DATABASE_SCHEMA` com os scripts de [`docs/modelo_banco.md`](modelo_banco.md) |
| --- | --- |
| PostgreSQL | `'dados_rfb.'` (as tabelas ficam no schema `dados_rfb`) |
| SQL Server | `'dados_rfb.'` |
| MySQL / MariaDB | `''`, com `name` = `dados_rfb` (no MySQL, schema e banco são a mesma coisa) |
| SQLite | `''` |
| Oracle | `''` se conectar com o usuário dono das tabelas; senão `'DADOS_RFB.'` |

Mais detalhes sobre os tipos de conexão estão no [quickstart do Adianti](https://www.adianti.com.br/framework-quickstart).

## 4. Grafo de relacionamentos (opcional)

O grafo é gerado pelo [CNPJ-full](https://github.com/bjverde/CNPJ-full), em Python. O código dele fica ao lado do sistema web, na pasta `www/CNPJ-full`, que o git do cnpjrfb ignora. O nome tem que ser exatamente `CNPJ-full`, com maiúsculas, que é o nome que o `git clone` cria. No Linux, `cnpj-full` não funciona.

1. O `montar-projeto` (passo 2) já baixa o CNPJ-full nessa pasta. Para atualizar depois, rode `./montar-projeto.sh --cnpjfull` (ou `.\montar-projeto.ps1 -CnpjFull`), que faz `git pull` em `www/CNPJ-full`.
2. Instale o Python 3.13 e as bibliotecas do CNPJ-full, conforme a [Instalação do CNPJ-full](https://github.com/bjverde/CNPJ-full/blob/master/docs/01-instalacao.md). No Docker do cnpjrfb isso já vem pronto (veja [Docker](docker.md#-python-e-cnpj-full-no-container)).
3. Informe ao CNPJ-full onde está o banco, no `.env` dele (`www/CNPJ-full/.env`, variável `CNPJ_DB_ARQUIVO`). Sem isso, ele usa o banco de teste que vem junto.

O comando que a tela executa é configurado na seção `cnpj_full` do `app/config/application.php`. Ele é versionado e vale igual no Docker, no Linux, no Windows e no Mac. Caminhos relativos são a partir da pasta `www/cnpjrfb`. O Python chamado é `python` no Windows e `python3` no Linux e no Mac; a versão é conferida pelo próprio CNPJ-full.

| Chave | Padrão | O que é |
|-------|--------|---------|
| `path` | `../CNPJ-full` | pasta do clone do CNPJ-full (ao lado de `www/cnpjrfb`) |
| `script` | `cnpj_full/consulta.py` | script de consulta, relativo à pasta do CNPJ-full |
| `nivel` | `3` | profundidade do grafo (`--nivel`) |
| `cache` | `1` | `1` reaproveita o grafo já gerado com a mesma carga do banco (`--cache`); `0` gera sempre |
| `grafos` | `app/output/grafos` | onde ficam os grafos gerados (`<cnpj>/grafo.html` e `cache.json`) |

A pasta `app/output/grafos` já vem no projeto, com o conteúdo ignorado pelo git. Ela é servida pelo Apache: a tela abre o `grafo.html` gerado num iframe e num link para nova aba.

A pasta `www/CNPJ-full` recebe um `.htaccess` com `Require all denied`, criado pelo `montar-projeto` (ou na primeira vez que um grafo é gerado), para o Apache não servir o `.env` nem o banco. Se usar outro servidor web (nginx, por exemplo), bloqueie essa pasta na configuração dele.

No Linux, o usuário do Apache precisa poder gravar na pasta dos grafos:

```bash
chown -R www-data:www-data www/cnpjrfb/app/output/grafos
```

## 5. Antes de publicar

O sistema não tem login, porque é uma consulta pública. Antes de deixá-lo acessível na internet, siga o checklist em [Segurança em produção](seguranca.md).
