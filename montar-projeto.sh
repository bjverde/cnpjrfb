#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────────────────────
# ATENÇÃO PARA IAs E DESENVOLVEDORES / CODING AGENTS & DEVELOPERS NOTE:
#
# CODIFICAÇÃO DO ARQUIVO: UTF-8 sem BOM (UTF-8 without BOM) e fim de linha LF.
#
# ESTE ARQUIVO DEVE SER SALVO OBRIGATORIAMENTE EM UTF-8 SEM BOM E LF.
# O BOM quebra a linha shebang (#!/usr/bin/env bash) no Linux/macOS/WSL/Git Bash.
# TODAS AS IAs DEVEM PRESERVAR O ENCODING UTF-8 SEM BOM E LF AO EDITAR ESTE ARQUIVO.
#
# Baseado no montar-projeto.sh do adianti-starter:
# https://github.com/bjverde/adianti-starter
# A versão PowerShell equivalente é o montar-projeto.ps1.
# ──────────────────────────────────────────────────────────────────────────────

set -euo pipefail

# ──────────────────────────────────────────────
# PARÂMETROS E CONFIGURAÇÕES
# ──────────────────────────────────────────────
MODO="auto"
DO_ADIANTI=false
UPDATE_FD5=false
DO_CNPJFULL=false
URL_SISTEMA=""

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$SCRIPT_DIR"
WEB_DIR="$PROJECT_ROOT/www/cnpjrfb"
CNPJFULL_DIR="$PROJECT_ROOT/www/CNPJ-full"
OLD_CNPJFULL_DIR="$WEB_DIR/app/CNPJ-full"
GRAFOS_DIR="$WEB_DIR/app/output/grafos"
TMP_DIR="$PROJECT_ROOT/tmp"
CONF_FILE="$PROJECT_ROOT/montar-projeto.conf"
MSG_EXEMPLO=" Uso: ./montar-projeto.sh [--modo auto|clone|zip] [--adianti] [--updateFD5] [--cnpjfull] [--tudo] [--url <url do sistema>]"

# CNPJ de demonstração do banco de teste do CNPJ-full (dados fictícios)
CNPJ_TESTE="10000001000190"

# Cores ANSI
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
CYAN='\033[0;36m'
NC='\033[0m'

write_red()    { printf '%b%s%b\n' "$RED" "$1" "$NC"; }
write_green()  { printf '%b%s%b\n' "$GREEN" "$1" "$NC"; }
write_yellow() { printf '%b%s%b\n' "$YELLOW" "$1" "$NC"; }
write_cyan()   { printf '%b%s%b\n' "$CYAN" "$1" "$NC"; }

show_help() {
    cat <<EOF
🚀 Monta o ambiente do cnpjrfb + CNPJ-full

$MSG_EXEMPLO

Sem parâmetro o script não faz nada.

Opções:
  -m, --modo <auto|clone|zip>  Define o modo de obtenção (padrão: auto)
      --adianti                Baixa o adianti-fork-framework na versão de
                               ADIANTI_VERSAO (montar-projeto.conf) para www/cnpjrfb
      --updateFD5, --update-fd5
                               Baixa a última versão do FormDin5
      --cnpjfull, --cnpj-full  Clona ou atualiza o CNPJ-full em www/CNPJ-full,
                               cria o .env e o .htaccess
      --tudo                   Tudo acima (--adianti --updateFD5 --cnpjfull)
      --url <url>              Opcional: URL do sistema (ex.: http://localhost/cnpjrfb)
                               para conferir HTTP 200 e o .env bloqueado (403 ou 404)
  -h, --help                   Exibe esta ajuda
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        -m|--modo)
            if [[ $# -lt 2 ]]; then
                write_red " ❌ Erro: o parâmetro '$1' exige um valor (auto, clone ou zip)."
                echo "$MSG_EXEMPLO"
                exit 1
            fi
            MODO="$2"
            shift 2
            ;;
        --modo=*)
            MODO="${1#*=}"
            shift
            ;;
        --adianti)
            DO_ADIANTI=true
            shift
            ;;
        --updateFD5|--update-fd5)
            UPDATE_FD5=true
            shift
            ;;
        --cnpjfull|--cnpj-full)
            DO_CNPJFULL=true
            shift
            ;;
        --tudo)
            DO_ADIANTI=true
            UPDATE_FD5=true
            DO_CNPJFULL=true
            shift
            ;;
        --url)
            if [[ $# -lt 2 ]]; then
                write_red " ❌ Erro: o parâmetro '$1' exige a URL do sistema."
                echo "$MSG_EXEMPLO"
                exit 1
            fi
            URL_SISTEMA="${2%/}"
            shift 2
            ;;
        --url=*)
            URL_SISTEMA="${1#*=}"
            URL_SISTEMA="${URL_SISTEMA%/}"
            shift
            ;;
        -h|--help)
            show_help
            exit 0
            ;;
        *)
            write_red " ❌ Parâmetro desconhecido: '$1'"
            echo "$MSG_EXEMPLO"
            exit 1
            ;;
    esac
done

case "$MODO" in
    auto|clone|zip) ;;
    *)
        write_red " ❌ Modo inválido: '$MODO'. Use: auto, clone ou zip."
        echo "$MSG_EXEMPLO"
        exit 1
        ;;
esac

# ──────────────────────────────────────────────
# ARQUIVO DE CONFIGURAÇÃO (montar-projeto.conf)
# ──────────────────────────────────────────────
ADIANTI_VERSAO=""
DATABASE_SCHEMA=""

# Lê CHAVE=valor; ignora linhas vazias e comentários (#). Não executa o arquivo.
read_conf() {
    local file="$1"
    local line key value
    if [[ ! -f "$file" ]]; then
        write_red " ❌ Arquivo de configuração não encontrado: '$file'."
        exit 1
    fi
    while IFS= read -r line || [[ -n "$line" ]]; do
        line="${line%$'\r'}"
        line="${line#"${line%%[![:space:]]*}"}"
        [[ -z "$line" || "${line:0:1}" == "#" || "$line" != *=* ]] && continue
        key="${line%%=*}"
        value="${line#*=}"
        key="${key%"${key##*[![:space:]]}"}"
        value="${value#"${value%%[![:space:]]*}"}"
        value="${value%"${value##*[![:space:]]}"}"
        case "$key" in
            ADIANTI_VERSAO)  ADIANTI_VERSAO="$value" ;;
            DATABASE_SCHEMA) DATABASE_SCHEMA="$value" ;;
        esac
    done < "$file"
}

read_conf "$CONF_FILE"

if [[ "$DO_ADIANTI" == true && -z "$ADIANTI_VERSAO" ]]; then
    write_red " ❌ ADIANTI_VERSAO não informada em '$CONF_FILE'."
    exit 1
fi

if [[ ! "$DATABASE_SCHEMA" =~ ^[A-Za-z0-9_.]*$ ]]; then
    write_red " ❌ DATABASE_SCHEMA inválido em '$CONF_FILE': use só letras, números, _ e o ponto final."
    exit 1
fi

# ──────────────────────────────────────────────
# FUNÇÕES AUXILIARES
# ──────────────────────────────────────────────
resolve_execution_mode() {
    local requested="$1"
    local has_git=false
    if command -v git >/dev/null 2>&1; then
        has_git=true
    fi

    if [[ "$requested" == "auto" ]]; then
        if [[ "$has_git" == true ]]; then
            echo "clone"
        else
            echo "zip"
        fi
        return
    fi

    if [[ "$requested" == "clone" && "$has_git" == false ]]; then
        write_red ' ❌ Git não encontrado no PATH. Instale o Git ou execute com "--modo zip" (ou "--modo auto").'
        echo "$MSG_EXEMPLO"
        exit 1
    fi

    echo "$requested"
}

download_file() {
    local url="$1"
    local dest="$2"

    if command -v curl >/dev/null 2>&1; then
        curl -fsSL "$url" -o "$dest"
    elif command -v wget >/dev/null 2>&1; then
        wget -qO "$dest" "$url"
    else
        write_red " ❌ Nem 'curl' nem 'wget' foram encontrados para baixar '$url'."
        exit 1
    fi
}

extract_zip() {
    local zip_path="$1"
    local dest_dir="$2"

    mkdir -p "$dest_dir"
    if command -v unzip >/dev/null 2>&1; then
        unzip -q -o "$zip_path" -d "$dest_dir"
    elif command -v python3 >/dev/null 2>&1; then
        python3 -m zipfile -e "$zip_path" "$dest_dir"
    else
        write_red " ❌ Nem 'unzip' nem 'python3' foram encontrados para descompactar '$zip_path'."
        exit 1
    fi
}

# Carrega caminhos ignorados no array associativo IGNORED_MAP
declare -A IGNORED_MAP=()

load_ignored_paths_fallback() {
    local target_dir="$1"
    local gitignore_file="$target_dir/.gitignore"
    shift
    local rel_paths=("$@")

    IGNORED_MAP=()
    [[ -f "$gitignore_file" ]] || return 0

    local -a rules_negated=()
    local -a rules_pattern=()
    local line negated

    while IFS= read -r line || [[ -n "$line" ]]; do
        line="${line%$'\r'}"
        line="${line#"${line%%[![:space:]]*}"}"
        line="${line%"${line##*[![:space:]]}"}"
        [[ -z "$line" || "${line:0:1}" == "#" ]] && continue

        negated=false
        if [[ "${line:0:1}" == "!" ]]; then
            negated=true
            line="${line:1}"
        fi
        rules_negated+=("$negated")
        rules_pattern+=("$line")
    done < "$gitignore_file"

    local rel i pat neg is_ignored anchored
    for rel in "${rel_paths[@]}"; do
        is_ignored=false
        for ((i = 0; i < ${#rules_pattern[@]}; i++)); do
            pat="${rules_pattern[$i]}"
            neg="${rules_negated[$i]}"
            anchored=false
            if [[ "${pat:0:1}" == "/" ]]; then
                anchored=true
                pat="${pat:1}"
            elif [[ "$pat" == *"/"* ]]; then
                anchored=true
            fi
            pat="${pat%/}"

            if [[ "$anchored" == true ]]; then
                # shellcheck disable=SC2053
                if [[ "$rel" == $pat || "$rel" == $pat/* ]]; then
                    if [[ "$neg" == true ]]; then is_ignored=false; else is_ignored=true; fi
                fi
            else
                # shellcheck disable=SC2053
                if [[ "$rel" == $pat || "$rel" == */$pat || "$rel" == $pat/* || "$rel" == */$pat/* ]]; then
                    if [[ "$neg" == true ]]; then is_ignored=false; else is_ignored=true; fi
                fi
            fi
        done
        if [[ "$is_ignored" == true ]]; then
            IGNORED_MAP["$rel"]=1
        fi
    done
}

load_ignored_paths() {
    local target_dir="$1"
    shift
    local rel_paths=("$@")

    IGNORED_MAP=()
    [[ ${#rel_paths[@]} -eq 0 ]] && return 0
    [[ -f "$target_dir/.gitignore" ]] || return 0

    # Sem git, ou fora de um clone do git (projeto baixado em ZIP): leitura própria do .gitignore
    if ! command -v git >/dev/null 2>&1 \
        || [[ "$(git -C "$target_dir" rev-parse --is-inside-work-tree 2>/dev/null)" != "true" ]]; then
        load_ignored_paths_fallback "$target_dir" "${rel_paths[@]}"
        return 0
    fi

    local ignored_entry
    while IFS= read -r -d '' ignored_entry; do
        [[ -n "$ignored_entry" ]] && IGNORED_MAP["$ignored_entry"]=1
    done < <(printf '%s\0' "${rel_paths[@]}" | git -C "$target_dir" check-ignore --no-index --stdin -z 2>/dev/null || true)
}

# Políticas:
#   GitIgnore - atualiza o que está no .gitignore do destino, preserva o resto, copia o que é novo
#   Replace   - apaga o destino e copia tudo
#   Update    - sobrescreve todos os arquivos, sem apagar nada do destino
copy_directory_content() {
    local source_dir="$1"
    local target_dir="$2"
    local update_policy="$3"

    if [[ ! -d "$source_dir" ]]; then
        write_red " ❌ Diretório de origem não encontrado: '$source_dir'."
        exit 1
    fi

    if [[ "$update_policy" == "Replace" && -d "$target_dir" ]]; then
        write_yellow "   🔄 Removendo versão anterior em '$target_dir'..."
        rm -rf "$target_dir"
    fi

    mkdir -p "$target_dir"

    local -a rel_files=()
    local abs_source
    abs_source="$(cd "$source_dir" && pwd)"

    while IFS= read -r -d '' file; do
        rel_files+=("${file#./}")
    done < <(cd "$abs_source" && find . -type f -not -path './.git/*' -not -path './.git' -print0)

    if [[ "$update_policy" == "GitIgnore" && ${#rel_files[@]} -gt 0 ]]; then
        load_ignored_paths "$target_dir" "${rel_files[@]}"
    fi

    local copied_new=0
    local updated_ignored=0
    local preserved=0
    local rel src_path dest_path dest_dir

    for rel in "${rel_files[@]}"; do
        src_path="$abs_source/$rel"
        dest_path="$target_dir/$rel"
        dest_dir="$(dirname "$dest_path")"
        [[ -d "$dest_dir" ]] || mkdir -p "$dest_dir"

        if [[ "$update_policy" == "Replace" || "$update_policy" == "Update" ]]; then
            cp -f "$src_path" "$dest_path"
            copied_new=$((copied_new + 1))
        elif [[ "$update_policy" == "GitIgnore" ]]; then
            if [[ ! -e "$dest_path" ]]; then
                cp "$src_path" "$dest_path"
                copied_new=$((copied_new + 1))
            elif [[ -n "${IGNORED_MAP[$rel]:-}" ]]; then
                cp -f "$src_path" "$dest_path"
                updated_ignored=$((updated_ignored + 1))
            else
                preserved=$((preserved + 1))
            fi
        else
            if [[ ! -e "$dest_path" ]]; then
                cp "$src_path" "$dest_path"
                copied_new=$((copied_new + 1))
            else
                preserved=$((preserved + 1))
            fi
        fi
    done

    if [[ "$update_policy" == "GitIgnore" ]]; then
        write_cyan "   📊 Novos: $copied_new | Atualizados (.gitignore): $updated_ignored | Preservados: $preserved"
    else
        write_cyan "   📊 Arquivos instalados: $copied_new"
    fi
}

# Baixa um repositório (clone ou ZIP) para uma pasta temporária e devolve, em
# FETCHED_DIR, a pasta de origem (já com o sub_path).
FETCHED_DIR=""
FETCHED_CLEANUP=""

fetch_repository() {
    local name="$1"
    local repo_url="$2"
    local zip_url="$3"
    local sub_path="$4"
    local git_ref="$5"
    local modo_efetivo="$6"

    mkdir -p "$TMP_DIR"
    if [[ "$modo_efetivo" == "clone" ]]; then
        local temp_clone_dir="$TMP_DIR/${name}-clone"
        rm -rf "$temp_clone_dir"
        if [[ -n "$git_ref" ]]; then
            write_cyan "   🔗 Clonando '$repo_url' (tag $git_ref, --depth 1) em área temporária..."
            git -c advice.detachedHead=false clone --quiet --depth 1 --branch "$git_ref" "$repo_url" "$temp_clone_dir"
        else
            write_cyan "   🔗 Clonando '$repo_url' (--depth 1) em área temporária..."
            git clone --quiet --depth 1 --single-branch "$repo_url" "$temp_clone_dir"
        fi
        FETCHED_DIR="$temp_clone_dir"
        FETCHED_CLEANUP="$temp_clone_dir"
    else
        local zip_path="$TMP_DIR/${name}.zip"
        local extract_dir="$TMP_DIR/${name}-extract"
        rm -rf "$extract_dir" "$zip_path"
        write_cyan "   🔗 Baixando ZIP de '$zip_url'..."
        download_file "$zip_url" "$zip_path"
        write_cyan "   📦 Descompactando '$zip_path'..."
        extract_zip "$zip_path" "$extract_dir"
        rm -f "$zip_path"

        local repo_root_dir="$extract_dir"
        local -a top_items=()
        while IFS= read -r -d '' entry; do
            top_items+=("$entry")
        done < <(find "$extract_dir" -mindepth 1 -maxdepth 1 -print0)
        if [[ ${#top_items[@]} -eq 1 && -d "${top_items[0]}" ]]; then
            repo_root_dir="${top_items[0]}"
        fi
        FETCHED_DIR="$repo_root_dir"
        FETCHED_CLEANUP="$extract_dir"
    fi

    if [[ -n "$sub_path" ]]; then
        FETCHED_DIR="$FETCHED_DIR/$sub_path"
    fi
}

# ──────────────────────────────────────────────
# ETAPAS
# ──────────────────────────────────────────────
DATABASE_SCHEMA_LINE_PREFIX="define('DATABASE_SCHEMA'"

step_adianti() {
    local modo_efetivo="$1"
    local tag="v$ADIANTI_VERSAO"
    fetch_repository "adianti-fork-framework" \
        "https://github.com/bjverde/adianti-fork-framework.git" \
        "https://github.com/bjverde/adianti-fork-framework/archive/refs/tags/$tag.zip" \
        "framework" "$tag" "$modo_efetivo"

    write_cyan "   📂 Aplicando arquivos em '$WEB_DIR' (política: GitIgnore)..."
    copy_directory_content "$FETCHED_DIR" "$WEB_DIR" "GitIgnore"
    rm -rf "$FETCHED_CLEANUP"

    local version_file="$WEB_DIR/lib/VERSION"
    local versao_instalada=""
    if [[ -f "$version_file" ]]; then
        versao_instalada="$(tr -d '[:space:]' < "$version_file")"
    fi
    if [[ "$versao_instalada" != "$ADIANTI_VERSAO" ]]; then
        write_red "   ❌ Versão instalada ('$versao_instalada') diferente de ADIANTI_VERSAO ('$ADIANTI_VERSAO'). Confira '$version_file'."
        exit 1
    fi
    write_green "   ✅ Adianti atualizado para a versão $versao_instalada"

    # O init.php vem do framework; o DATABASE_SCHEMA do cnpjrfb é acrescentado no fim.
    local init_file="$WEB_DIR/init.php"
    if grep -qF "$DATABASE_SCHEMA_LINE_PREFIX" "$init_file"; then
        write_cyan "   ℹ️  init.php já tem o DATABASE_SCHEMA (mantido como está)."
    else
        [[ -n "$(tail -c1 "$init_file")" ]] && printf '\n' >> "$init_file"
        printf "%s,'%s'); //Informe o nome do esquema com PONTO no final. Exemplo: RFB.\n" \
            "$DATABASE_SCHEMA_LINE_PREFIX" "$DATABASE_SCHEMA" >> "$init_file"
        write_green "   ✅ DATABASE_SCHEMA ('$DATABASE_SCHEMA') acrescentado no fim do init.php"
    fi
}

step_formdin5() {
    local modo_efetivo="$1"
    local target="$WEB_DIR/app/lib/widget/FormDin5"
    fetch_repository "formDin5" \
        "https://github.com/bjverde/formDin5.git" \
        "https://github.com/bjverde/formDin5/archive/HEAD.zip" \
        "FormDin5/lib/widget/FormDin5" "" "$modo_efetivo"

    write_cyan "   📂 Aplicando arquivos em '$target' (política: Replace)..."
    copy_directory_content "$FETCHED_DIR" "$target" "Replace"
    rm -rf "$FETCHED_CLEANUP"

    local helper_file="$target/helpers/FormDinHelper.class.php"
    if [[ -f "$helper_file" ]]; then
        local formdin_version
        formdin_version="$(sed -nE "s/.*const[[:space:]]+FORMDIN_VERSION[[:space:]]*=[[:space:]]*['\"]([^'\"]+)['\"].*/\1/p" "$helper_file" | head -n 1)"
        if [[ -n "$formdin_version" ]]; then
            write_green "   ✅ FormDin5 atualizado para a versão $formdin_version"
        fi
    fi
}

step_cnpjfull() {
    local modo_efetivo="$1"

    # Migração do caminho antigo (www/cnpjrfb/app/CNPJ-full -> www/CNPJ-full)
    if [[ -d "$OLD_CNPJFULL_DIR" && ! -d "$CNPJFULL_DIR" ]]; then
        write_yellow "   🔄 Migrando CNPJ-full de '$OLD_CNPJFULL_DIR' para '$CNPJFULL_DIR'..."
        mv "$OLD_CNPJFULL_DIR" "$CNPJFULL_DIR"
        write_green "   ✅ CNPJ-full movido com .env e dados preservados."
        if [[ -f "$CNPJFULL_DIR/.env" ]]; then
            local env_db_migrado
            env_db_migrado="$(read_env_value "$CNPJFULL_DIR/.env" "CNPJ_DB_ARQUIVO")"
            if [[ "$env_db_migrado" == ../* || "$env_db_migrado" == ..\\* ]]; then
                write_yellow "   ⚠️  CNPJ_DB_ARQUIVO='$env_db_migrado' no .env é um caminho relativo que começa com ../."
                write_yellow "      Revise-o em '$CNPJFULL_DIR/.env' (ex.: ../cnpjrfb/app/database/cnpjrfb.db)."
            fi
        fi
    elif [[ -d "$OLD_CNPJFULL_DIR" && -d "$CNPJFULL_DIR" ]]; then
        write_yellow "   ⚠️  A pasta antiga '$OLD_CNPJFULL_DIR' e a nova '$CNPJFULL_DIR' existem."
        write_yellow "      Nada foi movido nem apagado; o script usará a nova ('$CNPJFULL_DIR')."
    fi

    if [[ -d "$CNPJFULL_DIR/.git" ]]; then
        if command -v git >/dev/null 2>&1; then
            write_cyan "   🔄 Atualizando o CNPJ-full (git pull --ff-only)..."
            if ! git -C "$CNPJFULL_DIR" pull --ff-only --quiet; then
                write_yellow "   ⚠️  Não foi possível atualizar o CNPJ-full (alterações locais?). Seguindo com a versão atual."
            fi
        else
            write_yellow "   ⚠️  Git não encontrado: o CNPJ-full não foi atualizado."
        fi
    elif [[ -d "$CNPJFULL_DIR" && "$modo_efetivo" == "zip" ]]; then
        fetch_repository "CNPJ-full" "" "https://github.com/bjverde/CNPJ-full/archive/HEAD.zip" "" "" "zip"
        write_cyan "   📂 Atualizando arquivos em '$CNPJFULL_DIR' (o .env e os dados são mantidos)..."
        copy_directory_content "$FETCHED_DIR" "$CNPJFULL_DIR" "Update"
        rm -rf "$FETCHED_CLEANUP"
    elif [[ -d "$CNPJFULL_DIR" ]]; then
        write_yellow "   ⚠️  '$CNPJFULL_DIR' existe e não é um clone do git: não foi atualizado."
        write_yellow "      Para atualizar, rode com '--modo zip' ou troque a pasta por um 'git clone'."
    elif [[ "$modo_efetivo" == "clone" ]]; then
        write_cyan "   🔗 Clonando 'https://github.com/bjverde/CNPJ-full.git' em '$CNPJFULL_DIR'..."
        git clone --quiet https://github.com/bjverde/CNPJ-full.git "$CNPJFULL_DIR"
    else
        fetch_repository "CNPJ-full" "" "https://github.com/bjverde/CNPJ-full/archive/HEAD.zip" "" "" "zip"
        write_cyan "   📂 Copiando o CNPJ-full para '$CNPJFULL_DIR'..."
        copy_directory_content "$FETCHED_DIR" "$CNPJFULL_DIR" "Update"
        rm -rf "$FETCHED_CLEANUP"
    fi

    if [[ -f "$CNPJFULL_DIR/.env" ]]; then
        write_cyan "   ℹ️  .env do CNPJ-full já existe (mantido como está)."
    else
        cp "$CNPJFULL_DIR/.env.example" "$CNPJFULL_DIR/.env"
        write_green "   ✅ .env criado a partir do .env.example (banco de teste, dados fictícios)."
    fi

    if [[ ! -f "$CNPJFULL_DIR/.htaccess" ]]; then
        printf 'Require all denied\n' > "$CNPJFULL_DIR/.htaccess"
        write_green "   ✅ .htaccess criado: o Apache não serve nada da pasta do CNPJ-full."
    fi

    mkdir -p "$GRAFOS_DIR"
    write_cyan "   ℹ️  No Linux, o usuário do servidor web precisa gravar em '$GRAFOS_DIR'."
    write_cyan "      Exemplo (Debian/Ubuntu): sudo chown -R www-data:www-data '$GRAFOS_DIR'"
    write_green "   ✅ CNPJ-full pronto em '$CNPJFULL_DIR'"
}

# ──────────────────────────────────────────────
# VALIDAÇÃO FINAL
# ──────────────────────────────────────────────
VALID_OK=0
VALID_FAIL=0
VALID_WARN=0
check_ok()   { write_green  "   ✅ $1"; VALID_OK=$((VALID_OK + 1)); }
check_fail() { write_red    "   ❌ $1"; VALID_FAIL=$((VALID_FAIL + 1)); }
check_warn() { write_yellow "   ⚠️  $1"; VALID_WARN=$((VALID_WARN + 1)); }

find_python() {
    local candidate
    for candidate in python3 python; do
        if command -v "$candidate" >/dev/null 2>&1 \
            && "$candidate" -c 'import sys; sys.exit(0 if sys.version_info >= (3, 13) else 1)' >/dev/null 2>&1; then
            echo "$candidate"
            return 0
        fi
    done
    return 1
}

# Valor de uma chave do .env do CNPJ-full (sem aspas).
read_env_value() {
    local file="$1" key="$2" line value=""
    [[ -f "$file" ]] || return 0
    while IFS= read -r line || [[ -n "$line" ]]; do
        line="${line%$'\r'}"
        line="${line#"${line%%[![:space:]]*}"}"
        [[ "$line" == "$key="* ]] || continue
        value="${line#*=}"
        value="${value%"${value##*[![:space:]]}"}"
        value="${value#\"}"; value="${value%\"}"
        value="${value#\'}"; value="${value%\'}"
    done < "$file"
    echo "$value"
}

validate() {
    if [[ "$DO_ADIANTI" == true ]]; then
        local versao_instalada=""
        [[ -f "$WEB_DIR/lib/VERSION" ]] && versao_instalada="$(tr -d '[:space:]' < "$WEB_DIR/lib/VERSION")"
        if [[ "$versao_instalada" == "$ADIANTI_VERSAO" ]]; then
            check_ok "Adianti $versao_instalada (lib/VERSION igual a ADIANTI_VERSAO)"
        else
            check_fail "lib/VERSION ('$versao_instalada') diferente de ADIANTI_VERSAO ('$ADIANTI_VERSAO')"
        fi

        local total_schema
        total_schema="$(grep -cF "$DATABASE_SCHEMA_LINE_PREFIX" "$WEB_DIR/init.php" || true)"
        if [[ "$total_schema" == "1" ]]; then
            check_ok "init.php com uma linha de DATABASE_SCHEMA"
        else
            check_fail "init.php com $total_schema linhas de DATABASE_SCHEMA (esperado: 1)"
        fi
    fi

    if [[ "$DO_CNPJFULL" == true ]]; then
        [[ -f "$CNPJFULL_DIR/cnpj_full/consulta.py" ]] && check_ok "CNPJ-full em www/CNPJ-full" || check_fail "CNPJ-full não encontrado em '$CNPJFULL_DIR'"
        [[ -f "$CNPJFULL_DIR/.env" ]] && check_ok ".env do CNPJ-full" || check_fail ".env não encontrado em '$CNPJFULL_DIR'"
        [[ -f "$CNPJFULL_DIR/.htaccess" ]] && check_ok ".htaccess do CNPJ-full" || check_fail ".htaccess não encontrado em '$CNPJFULL_DIR'"

        # Banco SQLite das consultas e do grafo (padrão: banco de teste)
        local arquivo_db
        arquivo_db="$(read_env_value "$CNPJFULL_DIR/.env" "CNPJ_DB_ARQUIVO")"
        [[ -z "$arquivo_db" ]] && arquivo_db="dados/teste/cnpj_teste.db"
        local caminho_db="$arquivo_db"
        [[ "$arquivo_db" == /* || "$arquivo_db" =~ ^[A-Za-z]: ]] || caminho_db="$CNPJFULL_DIR/$arquivo_db"
        if [[ -f "$caminho_db" ]]; then
            check_ok "Banco SQLite do .env encontrado ($arquivo_db)"
        else
            check_fail "Banco SQLite do .env não encontrado: '$caminho_db' (CNPJ_DB_ARQUIVO)"
        fi

        local python_cmd=""
        if python_cmd="$(find_python)"; then
            check_ok "Python $("$python_cmd" -c 'import platform; print(platform.python_version())') ($python_cmd)"
            if "$python_cmd" -c 'import pandas, numpy, numexpr, networkx, dotenv, psycopg' >/dev/null 2>&1; then
                check_ok "Bibliotecas do requirements.txt do CNPJ-full"
                local saida_teste="$TMP_DIR/validacao-grafo"
                rm -rf "$saida_teste"
                mkdir -p "$TMP_DIR"
                if (cd "$CNPJFULL_DIR" && "$python_cmd" cnpj_full/consulta.py cnpj "$CNPJ_TESTE" "$saida_teste" --nivel 1 --viz >/dev/null 2>&1) \
                    && [[ -f "$saida_teste/grafo.html" ]]; then
                    check_ok "Grafo do CNPJ de teste $CNPJ_TESTE gerado"
                else
                    check_warn "Não foi possível gerar o grafo do CNPJ de teste $CNPJ_TESTE (o .env aponta para outro banco?)"
                fi
                rm -rf "$saida_teste"
            else
                check_fail "Faltam bibliotecas do CNPJ-full. Instale com: $python_cmd -m pip install -r www/CNPJ-full/requirements.txt"
            fi
        else
            check_fail "Python 3.13 ou superior não encontrado (python3 ou python no PATH)"
        fi
    fi

    if [[ -n "$URL_SISTEMA" ]]; then
        if command -v curl >/dev/null 2>&1; then
            local code
            code="$(curl -s -o /dev/null -w '%{http_code}' "$URL_SISTEMA/" || true)"
            [[ "$code" == "200" ]] && check_ok "Sistema responde HTTP 200 em $URL_SISTEMA/" || check_fail "Sistema respondeu HTTP $code em $URL_SISTEMA/ (esperado: 200)"
            local base_pai url_env
            if [[ "$URL_SISTEMA" == *"://"*"/"* ]]; then
                base_pai="${URL_SISTEMA%/*}"
                url_env="$base_pai/CNPJ-full/.env"
            else
                url_env="$URL_SISTEMA/CNPJ-full/.env"
            fi
            code="$(curl -s -o /dev/null -w '%{http_code}' "$url_env" || true)"
            if [[ "$code" == "403" || "$code" == "404" ]]; then
                check_ok ".env do CNPJ-full protegido (HTTP $code em $url_env)"
            else
                check_fail ".env do CNPJ-full respondeu HTTP $code em $url_env (esperado: 403 ou 404)"
            fi
        else
            check_warn "curl não encontrado: validação da URL não feita"
        fi
    fi
}

# ──────────────────────────────────────────────
# INÍCIO / APRESENTAÇÃO
# ──────────────────────────────────────────────
declare -a STEPS=()
[[ "$DO_ADIANTI" == true ]] && STEPS+=("adianti")
[[ "$UPDATE_FD5" == true ]] && STEPS+=("formdin5")
[[ "$DO_CNPJFULL" == true ]] && STEPS+=("cnpjfull")

SECONDS=0
if [[ -t 1 ]]; then
    clear || true
fi

echo ""
write_green " 🚀 Monta o ambiente do cnpjrfb + CNPJ-full"
echo ""
if [[ ${#STEPS[@]} -eq 0 ]]; then
    write_yellow " ⚠️  Nenhuma ação selecionada. Informe ao menos um parâmetro (ou --tudo)."
    echo ""
    show_help
    echo ""
    exit 0
fi

MODO_EFETIVO="$(resolve_execution_mode "$MODO")"

write_yellow " ⚠️  Aviso Inicial:"
if [[ "$DO_ADIANTI" == true ]]; then
    write_yellow "    • Em www/cnpjrfb, arquivos listados no www/cnpjrfb/.gitignore (framework) serão atualizados;"
    write_yellow "      arquivos fora do .gitignore (código do cnpjrfb) serão preservados."
fi
if [[ "$UPDATE_FD5" == true ]]; then
    write_yellow "    • A pasta www/cnpjrfb/app/lib/widget/FormDin5/ será apagada e atualizada com a versão mais recente."
fi
if [[ "$DO_CNPJFULL" == true ]]; then
    write_yellow "    • O CNPJ-full em www/CNPJ-full será clonado ou atualizado; o .env e os dados são mantidos."
fi
echo ""
write_yellow " 📁 Pasta Raiz                  : $PROJECT_ROOT"
write_yellow " ⚙️  Modo (--modo)               : $MODO (efetivo: $MODO_EFETIVO)"
write_yellow " 📄 Configuração                : $CONF_FILE"
if [[ "$DO_ADIANTI" == true ]]; then
    write_yellow " 📦 Adianti (--adianti)         : adianti-fork-framework $ADIANTI_VERSAO"
    write_yellow " 🗄️  DATABASE_SCHEMA             : '$DATABASE_SCHEMA'"
else
    write_yellow " 📦 Adianti (--adianti)         : Não"
fi
if [[ "$UPDATE_FD5" == true ]]; then
    write_yellow " 📦 FormDin5 (--updateFD5)      : Sim (última versão)"
else
    write_yellow " 📦 FormDin5 (--updateFD5)      : Não"
fi
if [[ "$DO_CNPJFULL" == true ]]; then
    write_yellow " 🐍 CNPJ-full (--cnpjfull)      : Sim"
else
    write_yellow " 🐍 CNPJ-full (--cnpjfull)      : Não"
fi
write_yellow " 📦 Etapas a executar           : ${#STEPS[@]}"
echo ""

# ──────────────────────────────────────────────
# EXECUÇÃO DAS ETAPAS
# ──────────────────────────────────────────────
TOTAL_STEPS=${#STEPS[@]}
for ((i = 0; i < TOTAL_STEPS; i++)); do
    case "${STEPS[$i]}" in
        adianti)
            write_green " Etapa $((i + 1))/$TOTAL_STEPS - Montando: adianti-fork-framework $ADIANTI_VERSAO"
            step_adianti "$MODO_EFETIVO"
            ;;
        formdin5)
            write_green " Etapa $((i + 1))/$TOTAL_STEPS - Montando: FormDin5"
            step_formdin5 "$MODO_EFETIVO"
            ;;
        cnpjfull)
            write_green " Etapa $((i + 1))/$TOTAL_STEPS - Montando: CNPJ-full"
            step_cnpjfull "$MODO_EFETIVO"
            ;;
    esac
    echo ""
done

write_green " 🔎 Validação"
validate
echo ""
write_cyan " 📊 Validação: $VALID_OK ok | $VALID_WARN aviso(s) | $VALID_FAIL falha(s)"

# ──────────────────────────────────────────────
# FIM
# ──────────────────────────────────────────────
write_yellow " ⏱️  O script levou ${SECONDS} segundos para executar."
if [[ $VALID_FAIL -gt 0 ]]; then
    write_red " ❌ Finalizado com falhas. Veja os itens acima."
    echo ""
    exit 1
fi
write_green " ✅ Finalizado !!"
echo ""
