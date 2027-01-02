# AGENTS.md

- `.agents/` — diretório onde ficam as skills dos agentes de IA.

## Idioma e Comunicação

- Responda preferencialmente em **português (pt-BR)**, de forma objetiva e clara.
- Mantenha comentários de código, mensagens de commit e documentação consistentes com o idioma do projeto.

## Versões e changelog

- **Numeração:** use o [versionamento semântico](https://semver.org/lang/pt-BR/).
  Enquanto a versão começar com 0, funcionalidade nova ou mudança incompatível
  aumenta o segundo número (0.6.0 → 0.7.0), e correção aumenta o terceiro
  (0.6.0 → 0.6.1). A passagem para a 1.0.0 é decisão de um humano.
- **Issues:** cada versão tem um milestone no GitHub, com o nome `vx.y.z`. Se o da
  próxima versão não existir, crie-o. Associe a ele toda issue que entrar na versão.
- **Changelog:** registre cada mudança em `CHANGELOG.md` e `CHANGELOG.en.md`, na
  seção "Não lançado", com o número da issue, na mesma alteração.
- **Quem fecha a versão:** só um humano, com um comando explícito, como "feche a
  versão 0.7.0". Terminar as issues ou aprovar um pull request não é esse comando.
  Sem ele, não mude o número da versão, não crie tag nem release e não comece a
  versão seguinte. Você pode sugerir o fechamento e o número.

Quando receber o comando para fechar a versão:

1. Confira as issues do milestone. Se alguma estiver aberta, pergunte se ela passa
   para a próxima versão.
2. Em um só commit, mude o número em `www\cnpjrfb\app\config\application.php` na vairavel `system_version` e, nos dois changelogs,
   troque "Não lançado" pelo número e pela data, deixando uma seção "Não lançado"
   vazia acima.
3. Use no título do commit exatamente `🚀  v x.y.z`, com dois espaços depois do
   emoji. No corpo, liste o número e o título de todas as issues da versão. Dê o
   mesmo título ao pull request.
4. Quando esse commit chega à `main`, o GitHub cria nele a tag `vx.y.z` e uma release
   com o mesmo nome (`.github/workflows/versao.yml`). O texto traz as mudanças do
   changelog e todas as issues já fechadas que foram citadas nos commits desde a
   versão anterior. Não as crie à mão; confira se saíram certas.
5. Feche o milestone.


## Boas Práticas e Convenções

- **Fins de linha:** siga o configurado em `.gitattributes` (`LF` para arquivos PHP, HTML, CSS, JS, SQL, JSON, XML, INI, MD, YAML, `.htaccess` e `.sh`; `CRLF` apenas para `.bat`, `.cmd` e `.ps1`).
- **Arquivos ignorados:** respeite o `.gitignore` da raiz e o `system/.gitignore` antes de sugerir ou adicionar arquivos versionados.
- **Alterações mínimas:** faça mudanças focadas no escopo solicitado, evitando refatorações desnecessárias em código não relacionado.
- **Preservação de documentação:** mantenha comentários e docblocks existentes que não façam parte da alteração solicitada.
- **Segurança:** nunca versione credenciais, tokens, senhas ou arquivos de configuração local sensíveis (`.env`).

## Scripts
- Scripts `.sh`, `.bat`, `.cmd` e documentos em UTF-8 sem BOM (o BOM quebra a linha `#!/usr/bin/env bash`). Pode usar acentos e ícones nas mensagens; os de sucesso, aviso e erro já vêm das funções da biblioteca.
- Scripts PowerShell (`.ps1`) devem ser salvos em **UTF-8 com BOM** (`UTF-8-SIG`) para compatibilidade com Windows PowerShell 5.1, evitando corrupção de acentuação e emojis/ícones.
- Em todo script (`.sh`, `.bat`, `.cmd`, `.ps1`) deve ter um cabeçalho informando a codificação exigida (UTF-8 sem BOM ou UTF-8 com BOM para `.ps1`).
- Final de linha sempre respeitar o arquivo `.gitattributes`.


## Arquivos
- Não use emojis ou caracteres especiais em nomes de arquivos


# Diretrizes de Ambiente e Testes

## Diretrizes sobre outro executaveis

### Permissão de Execução:
* É permitido executar comandos do Git no repositório (`git status`, `git diff`, `git log`, `git checkout`, `git branch`, `git branch`, etc.).
* É permitido executar comandos com PHP`
