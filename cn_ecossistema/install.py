#!/usr/bin/env python3
"""Instalador universal do CN Ecossistema.

Plataformas suportadas: Android/Termux, Linux e Windows.

O instalador é *declarado*: cada passo diz o que vai fazer antes de fazer, e
`--dry-run` mostra o plano inteiro sem tocar em nada. Não há etapa silenciosa,
não há coleta de dado do ambiente além do necessário para instalar.

Uso:
    python install.py                 # instala
    python install.py --dry-run       # só mostra o plano
    python install.py --sem-deps      # pula pip install
    python install.py --verificar     # apenas diagnostica o ambiente

CN SOLUÇÕES & ASSESSORIA — WhatsApp (98) 99967-8876
"""

from __future__ import annotations

import argparse
import os
import platform
import shutil
import subprocess
import sys
from pathlib import Path

PYTHON_MINIMO = (3, 10)
RAIZ = Path(__file__).resolve().parent

DEPENDENCIAS = [
    "psycopg2-binary>=2.9",
    "python-dotenv>=1.0",
    "requests>=2.31",
]

DIRETORIOS = ["dados", "dados/artefatos", "logs", "saida"]

MODELO_ENV = """\
# CN Ecossistema — configuração local
# Gerado pelo install.py. NÃO versionar este arquivo.

# Conexão direta com o PostgreSQL do Supabase (usada por score_modeling.py)
SUPABASE_DB_URL=

# API do projeto Supabase
SUPABASE_URL=
SUPABASE_ANON_KEY=

# Chave de serviço: só em servidor, nunca em app cliente.
SUPABASE_SERVICE_ROLE_KEY=

# Diretório de artefatos sob cadeia de custódia
CN_ARTEFATOS_DIR=./dados/artefatos
"""


# --------------------------------------------------------------------------
# Ambiente
# --------------------------------------------------------------------------

class Cor:
    OK = "\033[32m"
    AVISO = "\033[33m"
    ERRO = "\033[31m"
    FIM = "\033[0m"

    @classmethod
    def desligar(cls) -> None:
        cls.OK = cls.AVISO = cls.ERRO = cls.FIM = ""


def ok(msg: str) -> None:
    print(f"  {Cor.OK}[ok]{Cor.FIM}    {msg}")


def aviso(msg: str) -> None:
    print(f"  {Cor.AVISO}[aviso]{Cor.FIM} {msg}")


def erro(msg: str) -> None:
    print(f"  {Cor.ERRO}[erro]{Cor.FIM}  {msg}", file=sys.stderr)


def detectar_plataforma() -> str:
    """Termux precisa ser detectado antes de Linux — ele *é* Linux."""
    if "com.termux" in os.environ.get("PREFIX", ""):
        return "termux"
    sistema = platform.system().lower()
    if sistema == "linux":
        return "linux"
    if sistema == "windows":
        return "windows"
    if sistema == "darwin":
        return "macos"
    return sistema or "desconhecido"


def gerenciador_pacotes(plataforma: str) -> str | None:
    return {
        "termux": "pkg",
        "linux": "apt" if shutil.which("apt") else ("dnf" if shutil.which("dnf") else None),
        "windows": "winget" if shutil.which("winget") else None,
        "macos": "brew" if shutil.which("brew") else None,
    }.get(plataforma)


# --------------------------------------------------------------------------
# Passos
# --------------------------------------------------------------------------

def verificar_python() -> bool:
    atual = sys.version_info[:2]
    if atual < PYTHON_MINIMO:
        erro(f"Python {atual[0]}.{atual[1]} encontrado; mínimo {PYTHON_MINIMO[0]}.{PYTHON_MINIMO[1]}")
        return False
    ok(f"Python {atual[0]}.{atual[1]}")
    return True


def verificar_ferramentas() -> dict[str, bool]:
    ferramentas = {
        "git": "controle de versão",
        "psql": "cliente PostgreSQL (aplicar o DDL)",
        "supabase": "Supabase CLI (stack local)",
        "docker": "runtime do Supabase local",
        "sha256sum": "fixação de hash da cadeia de custódia",
        "ots": "OpenTimestamps (carimbo em blockchain)",
    }
    achados: dict[str, bool] = {}
    for cmd, para_que in ferramentas.items():
        presente = shutil.which(cmd) is not None
        achados[cmd] = presente
        (ok if presente else aviso)(f"{cmd:<11} {'disponível' if presente else 'ausente'} — {para_que}")
    return achados


def criar_diretorios(dry_run: bool) -> None:
    for nome in DIRETORIOS:
        destino = RAIZ / nome
        if destino.exists():
            ok(f"{nome}/ já existe")
            continue
        if dry_run:
            aviso(f"criaria {nome}/")
            continue
        destino.mkdir(parents=True, exist_ok=True)
        ok(f"criado {nome}/")


def criar_env(dry_run: bool) -> None:
    destino = RAIZ / ".env"
    if destino.exists():
        ok(".env já existe — preservado")
        return
    if dry_run:
        aviso("criaria .env a partir do modelo")
        return
    destino.write_text(MODELO_ENV, encoding="utf-8")
    try:
        destino.chmod(0o600)   # sem efeito prático no Windows, inofensivo
    except OSError:
        pass
    ok(".env criado — preencha as credenciais antes de rodar os scripts")


def instalar_dependencias(dry_run: bool) -> bool:
    if dry_run:
        aviso(f"instalaria: {', '.join(DEPENDENCIAS)}")
        return True

    comando = [sys.executable, "-m", "pip", "install", "--upgrade", *DEPENDENCIAS]
    print(f"  executando: {' '.join(comando)}")
    resultado = subprocess.run(comando, check=False)
    if resultado.returncode != 0:
        erro("pip falhou. Em Termux, psycopg2-binary pode exigir: pkg install postgresql libpq")
        return False
    ok("dependências instaladas")
    return True


def dica_plataforma(plataforma: str, achados: dict[str, bool]) -> None:
    gp = gerenciador_pacotes(plataforma)
    faltando = [c for c, presente in achados.items() if not presente]
    if not faltando:
        return

    print("\n  Para completar o ambiente:")
    if plataforma == "termux":
        print("    pkg install git postgresql python")
        print("    (Docker e Supabase CLI não rodam em Termux — use o Supabase remoto)")
    elif plataforma == "linux" and gp == "apt":
        print("    sudo apt install git postgresql-client coreutils")
        print("    curl -fsSL https://get.docker.com | sh")
    elif plataforma == "linux" and gp == "dnf":
        print("    sudo dnf install git postgresql coreutils docker")
    elif plataforma == "windows":
        print("    winget install Git.Git PostgreSQL.PostgreSQL Docker.DockerDesktop")
        print("    (sha256sum: use Get-FileHash -Algorithm SHA256 no PowerShell)")
    else:
        print(f"    instale manualmente: {', '.join(faltando)}")

    if not achados.get("supabase"):
        print("    npm install -g supabase   # ou veja https://supabase.com/docs/guides/cli")
    if not achados.get("ots"):
        print("    pip install opentimestamps-client")


# --------------------------------------------------------------------------

def main(argv: list[str] | None = None) -> int:
    p = argparse.ArgumentParser(description="Instalador universal do CN Ecossistema")
    p.add_argument("--dry-run", action="store_true", help="mostra o plano sem alterar nada")
    p.add_argument("--sem-deps", action="store_true", help="não roda pip install")
    p.add_argument("--verificar", action="store_true", help="apenas diagnostica o ambiente")
    p.add_argument("--sem-cor", action="store_true", help="saída sem códigos ANSI")
    args = p.parse_args(argv)

    if args.sem_cor or not sys.stdout.isatty():
        Cor.desligar()

    plataforma = detectar_plataforma()

    print("=" * 68)
    print("  CN ECOSSISTEMA — INSTALADOR")
    print(f"  Plataforma: {plataforma} ({platform.machine()})")
    print(f"  Raiz:       {RAIZ}")
    if args.dry_run:
        print("  Modo:       DRY-RUN (nada será alterado)")
    print("=" * 68)

    print("\n[1/5] Interpretador")
    if not verificar_python():
        return 1

    print("\n[2/5] Ferramentas externas")
    achados = verificar_ferramentas()

    if args.verificar:
        dica_plataforma(plataforma, achados)
        print("\nDiagnóstico concluído.")
        return 0

    print("\n[3/5] Diretórios de trabalho")
    criar_diretorios(args.dry_run)

    print("\n[4/5] Configuração")
    criar_env(args.dry_run)

    print("\n[5/5] Dependências Python")
    if args.sem_deps:
        aviso("pulado por --sem-deps")
    elif not instalar_dependencias(args.dry_run):
        return 1

    dica_plataforma(plataforma, achados)

    print("\n" + "=" * 68)
    print("  Próximos passos:")
    print("    1. Preencha o .env com as credenciais do projeto Supabase")
    print("    2. Aplique o schema:")
    print('       psql "$SUPABASE_DB_URL" -f cn_ecossistema_completo_v2.sql')
    print("    3. Confira a auditoria:")
    print('       psql "$SUPABASE_DB_URL" -c "select * from auditoria.verificar_cadeia()"')
    print("    4. Gere o ranking:  python score_modeling.py --saida saida/ranking.csv")
    print("=" * 68)
    print("  CN SOLUÇÕES & ASSESSORIA — WhatsApp (98) 99967-8876")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
