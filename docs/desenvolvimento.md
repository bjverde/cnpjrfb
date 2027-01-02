[← Voltar ao README](../README.md) | [Sumário da documentação](sumario.md)

# Desenvolvimento

## Estrutura de pastas

```
cnpjrfb/
├── README.md
├── montar-projeto.sh, montar-projeto.ps1   montam o ambiente (veja abaixo)
├── montar-projeto.conf           versão do Adianti (ADIANTI_VERSAO) e DATABASE_SCHEMA
├── docs/                         guias (sumario.md, instalacao.md, carga.md, modelo_banco.md...) e dicionário da RFB (cnpj-metadados.pdf)
│   ├── modelo_banco/             scripts de criação do banco
│   │   ├── mysql/ postgresql/ sqlite/ sqlserver/ oracle/
├── www/
│   └── cnpjrfb/                  sistema web (Adianti Framework + FormDin 5)
│       ├── index.php, engine.php, init.php, menu.xml
│       ├── .gitignore            lista o que vem do framework (não versionado)
│       ├── app/config/           application.php, maindatabase.php (conexão)
│       ├── app/control/maindatabase/
│       │   ├── views/            telas: listas (EmpresaList, EstabelecimentoList...) e fichas (cnpjFormView, SocioViewForm)
│       │   ├── controllers/      regras e tabelas de códigos (TipoEmpresaSituacao, TipoPorteEmpresa...)
│       │   └── dao/              consultas SQL do FormDin
│       ├── app/model/maindatabase/  Active Records do Adianti, um por tabela
│       ├── app/database/         cnpjrfb.db (demonstração)
│       ├── app/resources/        ajuda.html (os outros modelos HTML vêm do framework)
│       ├── app/CNPJ-full/        clone do CNPJ-full (baixado pelo montar-projeto, fora do Git)
│       ├── lib/, app/lib/, app/templates/   Adianti Framework, tema e FormDin 5 (baixados pelo montar-projeto, fora do Git)
│       └── vendor/               dependências do Composer (vêm do framework, fora do Git)
├── docker-compose.yml, debian13_apache_php85_pgsql.Dockerfile, config/
└── logs/, postgres_database/     dados do Docker (fora do Git)
```

## O que é versionado

O cnpjrfb versiona só o código do sistema. O Adianti Framework, o tema, o `vendor/` e o FormDin 5 são baixados pelo `montar-projeto` e estão listados no `www/cnpjrfb/.gitignore`, que segue o `.gitignore.exemplo-proj` do [adianti-fork-template](https://github.com/bjverde/adianti-fork-template). Os ajustes do cnpjrfb nesse arquivo estão marcados com `cnpjrfb:`.

* Não edite arquivos do framework: eles são sobrescritos quando o script roda de novo.
* Um arquivo novo do cnpjrfb numa pasta ignorada (por exemplo, `app/resources` ou `app/images`) precisa de uma exceção `!` no `www/cnpjrfb/.gitignore`.
* O `init.php` vem do framework. A única linha do cnpjrfb é a do `DATABASE_SCHEMA`, acrescentada pelo script com o valor do `montar-projeto.conf`.

## Atualizar a versão do Adianti

1. Troque `ADIANTI_VERSAO` no `montar-projeto.conf` pela versão nova. É o texto depois do `v` da tag do [adianti-fork-framework](https://github.com/bjverde/adianti-fork-framework/tags) (tag `v8.7.0.4` → `ADIANTI_VERSAO=8.7.0.4`).
2. Rode `./montar-projeto.sh --adianti` (ou `.\montar-projeto.ps1 -Adianti`). O script baixa a tag, atualiza os arquivos do framework e confere se o `www/cnpjrfb/lib/VERSION` ficou igual a `ADIANTI_VERSAO`.
3. Confira as telas (menus **Tabelas**, **Tabelas Apoio** e **Sistema**) e faça o commit do `montar-projeto.conf`.

O FormDin 5 não tem versão fixa: `--updateFD5` (ou `-updateFD5`) baixa sempre a última.

## Alterar o modelo de banco

Os scripts descritos em [`docs/modelo_banco.md`](modelo_banco.md) seguem o mesmo modelo em todos os bancos. Ao mudar uma tabela, altere os scripts de **todos** os bancos (MySQL, PostgreSQL, SQLite, SQL Server e Oracle) e os `_fk.sql` correspondentes.

Se mudar colunas, atualize também:

* o Active Record do sistema web (`www/cnpjrfb/app/model/maindatabase/<tabela>.class.php`);
* o [CNPJ-full](https://github.com/bjverde/CNPJ-full), que faz a carga e usa o mesmo modelo (colunas na ordem do CSV da RFB).

## Rodar o sistema localmente

Monte o ambiente uma vez com `./montar-projeto.sh --tudo` (ou `.\montar-projeto.ps1 -Tudo`) e rode:

```bash
cd www/cnpjrfb
php -S localhost:8080
```

Para testar com dados próprios, gere um SQLite com a carga do [CNPJ-full](carga.md) e aponte `CNPJ_DB_ARQUIVO` no `.env` do CNPJ-full para o arquivo (o `app/config/maindatabase.php` lê esse `.env`).

## Projetos irmãos

* [aphonsoar/Receita_Federal_do_Brasil_-_Dados_Publicos_CNPJ](https://github.com/aphonsoar/Receita_Federal_do_Brasil_-_Dados_Publicos_CNPJ): carga em Python para o PostgreSQL.
* [bjverde/CNPJ-full](https://github.com/bjverde/CNPJ-full): atualização do [CNPJ-full do Fabio Serpa](https://github.com/fabioserpa/CNPJ-full) para o layout novo. Carga em Python para SQLite/CSV, consultas e grafo, com o mesmo modelo de banco.
