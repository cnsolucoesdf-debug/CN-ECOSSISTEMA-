#!/usr/bin/env python3
"""Score de eficiência de prestadores — CN Ecossistema.

Lê a visão ``cn.vw_desempenho_prestador`` (Supabase/PostgreSQL) ou um CSV
equivalente e produz um ranking auditável.

O score é uma média ponderada de quatro eixos normalizados em [0, 1]:

    prazo      — entregou dentro do prazo contratado
    custo      — custo real frente ao previsto
    qualidade  — nota média das avaliações (1..5)
    retrabalho — proporção de OS que voltaram

Nenhum eixo é caixa-preta: o detalhamento por eixo sai junto do score, e o
CSV/JSON de saída é selável (``sha256sum``) para anexo em relatório.

Uso:
    python score_modeling.py --dsn "$SUPABASE_DB_URL"
    python score_modeling.py --csv desempenho.csv --saida ranking.csv
    python score_modeling.py --csv desempenho.csv --formato json

CN SOLUÇÕES & ASSESSORIA — WhatsApp (98) 99967-8876
"""

from __future__ import annotations

import argparse
import csv
import hashlib
import json
import os
import sys
from dataclasses import dataclass, asdict
from pathlib import Path
from typing import Any, Iterable, Sequence

# Pesos dos eixos. Somam 1.0 — o validador abaixo garante isso.
PESOS: dict[str, float] = {
    "prazo": 0.30,
    "custo": 0.25,
    "qualidade": 0.30,
    "retrabalho": 0.15,
}

CONSULTA = """
    select prestador_id, nome, especialidade, total_os, os_concluidas,
           os_retrabalho, horas_medias, prazo_medio_horas, fator_custo, nota_media
      from cn.vw_desempenho_prestador
     where total_os > 0
"""


@dataclass
class Desempenho:
    """Uma linha crua vinda do banco ou do CSV."""

    prestador_id: str
    nome: str
    especialidade: str | None
    total_os: int
    os_concluidas: int
    os_retrabalho: int
    horas_medias: float | None
    prazo_medio_horas: float | None
    fator_custo: float | None
    nota_media: float | None


@dataclass
class Score:
    prestador_id: str
    nome: str
    especialidade: str | None
    total_os: int
    eixo_prazo: float
    eixo_custo: float
    eixo_qualidade: float
    eixo_retrabalho: float
    score: float
    confianca: str


def _f(valor: Any) -> float | None:
    """Converte para float tolerando ``None`` e string vazia."""
    if valor is None or valor == "":
        return None
    try:
        return float(valor)
    except (TypeError, ValueError):
        return None


def _i(valor: Any) -> int:
    try:
        return int(float(valor))
    except (TypeError, ValueError):
        return 0


def _clamp(valor: float) -> float:
    return max(0.0, min(1.0, valor))


# --------------------------------------------------------------------------
# Eixos
# --------------------------------------------------------------------------

def eixo_prazo(d: Desempenho) -> float:
    """1.0 quando entrega em metade do prazo; 0.0 quando gasta o dobro."""
    if not d.horas_medias or not d.prazo_medio_horas:
        return 0.5  # sem dado: neutro, nunca punitivo
    razao = d.horas_medias / d.prazo_medio_horas
    return _clamp((2.0 - razao) / 1.5)


def eixo_custo(d: Desempenho) -> float:
    """1.0 quando gasta metade do previsto; 0.0 quando estoura o dobro."""
    if not d.fator_custo:
        return 0.5
    return _clamp((2.0 - d.fator_custo) / 1.5)


def eixo_qualidade(d: Desempenho) -> float:
    """Nota 1..5 reescalada para 0..1."""
    if not d.nota_media:
        return 0.5
    return _clamp((d.nota_media - 1.0) / 4.0)


def eixo_retrabalho(d: Desempenho) -> float:
    """1.0 sem retrabalho; cai linearmente até 0.0 em 100% de retorno."""
    if d.total_os <= 0:
        return 0.5
    return _clamp(1.0 - (d.os_retrabalho / d.total_os))


def confianca(d: Desempenho) -> str:
    """Volume de OS é o que sustenta o score. Poucas OS = leia com ressalva."""
    if d.total_os >= 30:
        return "alta"
    if d.total_os >= 10:
        return "media"
    return "baixa"


def calcular(d: Desempenho) -> Score:
    eixos = {
        "prazo": eixo_prazo(d),
        "custo": eixo_custo(d),
        "qualidade": eixo_qualidade(d),
        "retrabalho": eixo_retrabalho(d),
    }
    total = sum(PESOS[k] * v for k, v in eixos.items())
    return Score(
        prestador_id=d.prestador_id,
        nome=d.nome,
        especialidade=d.especialidade,
        total_os=d.total_os,
        eixo_prazo=round(eixos["prazo"], 4),
        eixo_custo=round(eixos["custo"], 4),
        eixo_qualidade=round(eixos["qualidade"], 4),
        eixo_retrabalho=round(eixos["retrabalho"], 4),
        score=round(total * 100, 2),
        confianca=confianca(d),
    )


# --------------------------------------------------------------------------
# Entrada
# --------------------------------------------------------------------------

def _linha(reg: dict[str, Any]) -> Desempenho:
    return Desempenho(
        prestador_id=str(reg.get("prestador_id", "")),
        nome=str(reg.get("nome", "")),
        especialidade=reg.get("especialidade") or None,
        total_os=_i(reg.get("total_os")),
        os_concluidas=_i(reg.get("os_concluidas")),
        os_retrabalho=_i(reg.get("os_retrabalho")),
        horas_medias=_f(reg.get("horas_medias")),
        prazo_medio_horas=_f(reg.get("prazo_medio_horas")),
        fator_custo=_f(reg.get("fator_custo")),
        nota_media=_f(reg.get("nota_media")),
    )


def ler_csv(caminho: Path) -> list[Desempenho]:
    with caminho.open(newline="", encoding="utf-8") as fh:
        return [_linha(reg) for reg in csv.DictReader(fh)]


def ler_banco(dsn: str) -> list[Desempenho]:
    try:
        import psycopg2
        import psycopg2.extras
    except ImportError:
        sys.exit(
            "psycopg2 não instalado. Rode: pip install psycopg2-binary\n"
            "Ou use --csv para trabalhar offline."
        )

    with psycopg2.connect(dsn) as conexao:
        with conexao.cursor(cursor_factory=psycopg2.extras.RealDictCursor) as cur:
            cur.execute(CONSULTA)
            return [_linha(dict(r)) for r in cur.fetchall()]


# --------------------------------------------------------------------------
# Saída
# --------------------------------------------------------------------------

CAMPOS = [
    "posicao", "prestador_id", "nome", "especialidade", "total_os",
    "eixo_prazo", "eixo_custo", "eixo_qualidade", "eixo_retrabalho",
    "score", "confianca",
]


def _com_posicao(scores: Sequence[Score]) -> list[dict[str, Any]]:
    return [{"posicao": i, **asdict(s)} for i, s in enumerate(scores, start=1)]


def escrever_csv(scores: Sequence[Score], destino: Path) -> None:
    with destino.open("w", newline="", encoding="utf-8") as fh:
        escritor = csv.DictWriter(fh, fieldnames=CAMPOS)
        escritor.writeheader()
        escritor.writerows(_com_posicao(scores))


def escrever_json(scores: Sequence[Score], destino: Path) -> None:
    destino.write_text(
        json.dumps(_com_posicao(scores), ensure_ascii=False, indent=2),
        encoding="utf-8",
    )


def imprimir(scores: Iterable[Score]) -> None:
    print(f"{'#':>3}  {'PRESTADOR':<28} {'OS':>4} {'SCORE':>7}  {'CONF':<6} EIXOS (pz/cu/ql/rt)")
    print("-" * 88)
    for i, s in enumerate(scores, start=1):
        eixos = f"{s.eixo_prazo:.2f}/{s.eixo_custo:.2f}/{s.eixo_qualidade:.2f}/{s.eixo_retrabalho:.2f}"
        print(f"{i:>3}  {s.nome[:28]:<28} {s.total_os:>4} {s.score:>7.2f}  {s.confianca:<6} {eixos}")


def selar(caminho: Path) -> str:
    """Hash de fixação do entregável, no padrão da cadeia de custódia CN."""
    h = hashlib.sha256()
    with caminho.open("rb") as fh:
        for bloco in iter(lambda: fh.read(65536), b""):
            h.update(bloco)
    return h.hexdigest()


# --------------------------------------------------------------------------

def main(argv: list[str] | None = None) -> int:
    if abs(sum(PESOS.values()) - 1.0) > 1e-9:
        sys.exit(f"Pesos inconsistentes: somam {sum(PESOS.values())}, deveriam somar 1.0")

    p = argparse.ArgumentParser(description="Score de eficiência de prestadores — CN Ecossistema")
    origem = p.add_mutually_exclusive_group()
    origem.add_argument("--dsn", help="DSN PostgreSQL. Padrão: $SUPABASE_DB_URL")
    origem.add_argument("--csv", type=Path, help="CSV com as colunas de cn.vw_desempenho_prestador")
    p.add_argument("--saida", type=Path, help="Arquivo de saída. Sem isso, imprime na tela.")
    p.add_argument("--formato", choices=("csv", "json"), default="csv")
    p.add_argument("--min-os", type=int, default=1, help="Descarta prestadores abaixo deste volume de OS")
    args = p.parse_args(argv)

    if args.csv:
        dados = ler_csv(args.csv)
    else:
        dsn = args.dsn or os.environ.get("SUPABASE_DB_URL")
        if not dsn:
            p.error("informe --dsn, defina SUPABASE_DB_URL ou use --csv")
        dados = ler_banco(dsn)

    dados = [d for d in dados if d.total_os >= args.min_os]
    if not dados:
        print("Nenhum prestador atende ao filtro.", file=sys.stderr)
        return 1

    scores = sorted((calcular(d) for d in dados), key=lambda s: s.score, reverse=True)

    if args.saida:
        if args.formato == "json":
            escrever_json(scores, args.saida)
        else:
            escrever_csv(scores, args.saida)
        print(f"{len(scores)} prestadores -> {args.saida}")
        print(f"sha256: {selar(args.saida)}")
    else:
        imprimir(scores)

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
