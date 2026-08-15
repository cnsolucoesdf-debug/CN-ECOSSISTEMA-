# Mapeamento de conformidade — CN Ecossistema

**CN Soluções & Assessoria** · norma → o que exige → onde entra no sistema

Este documento existe para uma pergunta específica: quando alguém questionar a
prova em juízo, qual linha do código responde por qual artigo da lei.

---

## Brasil

| Norma | O que exige | Onde entra |
|---|---|---|
| **CF art. 5º, LVI** | Inadmissibilidade de prova ilícita | Não existe captura oculta no schema. A credencial secundária abre o papel `restrito` (leitura mínima, auditada), nunca gravação furtiva. |
| **CPP art. 158-A** | Definição de cadeia de custódia | `cn.custodia_elo` — um elo por evento, do reconhecimento ao descarte. |
| **CPP art. 158-B** | As 10 etapas nominadas | Enum `cn.etapa_custodia` com exatamente os 10 valores legais. |
| **CPP art. 158-C** | Coleta por perito, encaminhamento a central | Campo `ator` no elo + `usuario_papel` com papel `perito`; a policy `custodia_insercao` exige `custodia.registrar`. |
| **CPP art. 158-D** | Recipiente lacrado, íntegro, identificado | `hash_sha256` (fixação) + `assinatura_rsa` + `rfc3161_token` no elo; `REVOKE UPDATE, DELETE` faz o lacre valer no banco. |
| **CPP art. 158-E** | Central de custódia com controle de entrada/saída | Etapas `recebimento` e `transporte`; encadeamento recusa INSERT se `hash_antes` ≠ `hash_depois` do elo anterior. |
| **CPP art. 158-F** | Registro do descarte | Etapa `descarte` — é um elo novo, nunca um DELETE. |
| **LGPD (13.709/2018) art. 6º** | Finalidade, adequação, necessidade | RBAC de permissão mínima; o papel `restrito` recebe só `os.ler`. |
| **LGPD art. 37** | Registro das operações de tratamento | `auditoria.evento` grava ator, ação, alvo e o antes/depois em JSONB. |
| **LGPD art. 46** | Medidas de segurança | RLS + RBAC + GRANT restritivo (três barreiras independentes). |
| **LGPD art. 16** | Eliminação após a finalidade | Etapa `descarte` assinada, com retenção declarada. |
| **Marco Civil (12.965/2014) art. 13** | Guarda de registros por 6 meses | `auditoria.evento.ocorrido_em` indexado; retenção é política, não apagamento. |
| **ICP-Brasil (MP 2.200-2/2001)** | Validade jurídica da assinatura | `assinatura_rsa` (RSA-2048/SHA-256 da CN) com certificado ICP-Brasil. |

---

## Europa e internacional

| Norma | O que exige | Onde entra |
|---|---|---|
| **eIDAS (UE 910/2014)** | Carimbo de tempo qualificado | `rfc3161_token` — meta: emissor qualificado europeu. |
| **ISO/IEC 27037** | Identificação, coleta e preservação | Etapas `reconhecimento`, `isolamento`, `fixacao`, `coleta`. |
| **ISO/IEC 27041** | Adequação e reprodutibilidade do método | `auditoria.verificar_cadeia()` reproduz o encadeamento inteiro do zero. |
| **ISO/IEC 27042** | Análise e interpretação | Etapa `processamento` com `hash_antes`/`hash_depois` por análise. |
| **ISO/IEC 27043** | Processo de investigação | Ordem de execução em `docs/arquitetura.md` §7. |
| **ISO 30121** | Governança do risco forense | `bot_master_protocolo.md` — diretrizes inegociáveis. |
| **NIST SP 800-86** | Integração de forense à resposta a incidente | Ledger consultável por ator e janela de tempo (`ix_evento_ator`). |
| **RFC 3161 / 5816** | Protocolo de carimbo de tempo | `rfc3161_token` no elo de custódia. |
| **ETSI EN 319 42x** | Requisitos de prestadores de carimbo | Critério de escolha do emissor do token. |

---

## Selagem de entregável

Todo material que sai do laboratório passa por:

```bash
sha256sum <arquivo>              # fixação
ots stamp <arquivo>              # carimbo em blockchain
python assinar_cn.py <arquivo>   # assinatura RSA CN
```

O `score_modeling.py` já imprime o SHA-256 do arquivo que gera, para que a
fixação não dependa de o operador lembrar do passo.

---

## O que este sistema deliberadamente NÃO faz

Registrado aqui porque a ausência também é requisito de projeto:

- não captura tela, câmera, microfone ou localização;
- não grava digitação;
- não instala componente que se esconda do usuário;
- não permite `UPDATE` ou `DELETE` em artefato, elo de custódia ou evento de
  auditoria — nem para administrador.

Pedido que exija qualquer um dos itens acima é recusado nessa camada, e a versão
auditável equivalente é oferecida no lugar.

---

**CN SOLUÇÕES & ASSESSORIA — WhatsApp (98) 99967-8876**
