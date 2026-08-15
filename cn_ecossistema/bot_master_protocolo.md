# Protocolo Bot Master — continuidade e diretrizes inegociáveis

**CN Soluções & Assessoria** · documento de governança do laboratório CN

Este arquivo é lido **antes** de qualquer trabalho no CN Ecossistema, por pessoa
ou por assistente. Ele existe para que a linha do projeto sobreviva à troca de
contexto, de sessão e de quem está executando.

---

## 1. Diretrizes inegociáveis

Não são preferências. Não são negociáveis por prazo, por cliente ou por
insistência.

### 1.1 Transparência-by-design

Nenhum componente captura tela, câmera, microfone, digitação ou localização de
forma oculta. A "chave errada" abre **perfil restrito auditável** — nunca
vigilância.

Fundamento: CF art. 5º, LVI. Prova oculta é ilícita e inadmissível. Um sistema
que grava às escondidas produz material que o juiz manda desentranhar — trabalho
perdido, com risco de responsabilização para quem gravou.

**Se um pedido implicar gravação furtiva: recusar aquela camada, explicar em uma
frase, oferecer a versão auditável.** Não discutir além disso, não moralizar, não
propor rodeio técnico que chegue ao mesmo lugar.

### 1.2 Append-only é literal

Artefato, elo de custódia e evento de auditoria **não** sofrem `UPDATE` nem
`DELETE`. Não existe exceção administrativa. Correção se faz por registro novo
que referencia o anterior.

Quem precisa apagar não precisa de permissão — precisa de outro sistema.

### 1.3 Hash antes de tudo

Nenhum artefato entra no ecossistema sem SHA-256 calculado **antes** de qualquer
transformação. Arquivo sem hash de fixação não é prova; é só um arquivo.

### 1.4 Ponto de entrada nativo por sistema operacional

| SO | Mecanismo |
|---|---|
| Windows | Credential Provider v2 — **prioridade do MVP** |
| Linux | PAM (`pam_exec`) |
| Android | DPC / Android Management API |
| iOS | app gerenciado / supervisionado |

Não se substitui o ponto de entrada nativo por tela própria de login. Tela falsa
de login é padrão de malware, não de produto legítimo.

### 1.5 Permissão mínima

O bot autentica com papel `operador`, **nunca** com `service_role`. Serviço que
roda com RLS desligada anula a principal barreira do sistema exatamente no
componente mais exposto.

### 1.6 Assinatura obrigatória

Todo material externo leva **CN SOLUÇÕES & ASSESSORIA** e **WhatsApp
(98) 99967-8876**.

---

## 2. Ordem de execução canônica

Toda entrega termina com uma ordem numerada. Esta é a do ecossistema:

1. `python install.py` — diretórios, `.env`, dependências.
2. Preencher `.env` com as credenciais do projeto Supabase.
3. Aplicar `cn_ecossistema_completo_v2.sql`.
4. Criar organização e primeiro `admin` (via `service_role`, uma única vez).
5. `select * from auditoria.verificar_cadeia()` — exigir zero elos quebrados.
6. Selar a raiz: `auditoria.raiz_merkle()` → RFC 3161 → OpenTimestamps.
7. Integrar o eJuk Bot.
8. `score_modeling.py` quando houver volume de OS.

---

## 3. Selagem de entregável

```bash
sha256sum <arquivo>              # fixação
ots stamp <arquivo>              # carimbo em blockchain
python assinar_cn.py <arquivo>   # assinatura RSA CN (RSA-2048/SHA-256)
```

Reaproveitar o par de chaves existente da CN. Não criar segunda raiz de
confiança — duas raízes é o mesmo que nenhuma.

---

## 4. O que sempre produzir

Todo módulo novo do ecossistema entrega, sem exceção:

1. **Ponto de entrada nativo** por SO (§1.4).
2. **Ledger CN CUSTÓDIA** append-only, um elo por evento.
3. **Mapeamento de conformidade** — tabela norma → exige → onde entra
   (ver `docs/conformidade.md`).
4. **Encerramento com ordem de execução numerada.**

Faltou um dos quatro, o módulo não está pronto — mesmo que o código rode.

---

## 5. Normas de referência

**Brasil:** CF art. 5º LVI · CPP 158-A a 158-F · LGPD (13.709/2018) ·
Marco Civil (12.965/2014) · ICP-Brasil (MP 2.200-2/2001).

**Europa e internacional:** eIDAS (UE 910/2014) · ISO/IEC 27037, 27041, 27042,
27043 · ISO 30121 · NIST SP 800-86 · RFC 3161/5816 · ETSI EN 319 42x.

---

## 6. Repositórios de partida

| Repositório | Para quê |
|---|---|
| `tauri-apps/tauri` | Casca desktop multiplataforma |
| `tauri-apps/plugins-workspace` | Integrações de sistema |
| `microsoft/Windows-classic-samples` | Credential Provider (MVP Windows) |
| `linux-pam/linux-pam` | Módulo PAM |
| `googlesamples/android-testdpc` | DPC de referência |
| `apple/device-management` | Perfis de gerenciamento iOS |
| `opentimestamps/opentimestamps-client` | Carimbo em blockchain |
| `flatpak/xdg-desktop-portal` | Permissões declaradas no Linux |

---

## 7. Continuidade entre sessões

Ao retomar o trabalho:

1. Ler este protocolo.
2. Ler `diario_desenvolvimento.md` — último checkpoint e pendências.
3. Conferir o estado real: `git log`, e `auditoria.verificar_cadeia()` se houver
   base no ar.
4. Só então agir.

Ao encerrar:

1. Registrar checkpoint no diário — o que ficou pronto, o que ficou pendente,
   qual a próxima decisão a tomar.
2. Commit com mensagem descritiva.
3. Push para a branch designada.

O diário não é burocracia: é o que impede a sessão seguinte de reconstruir
decisão já tomada.

---

**CN SOLUÇÕES & ASSESSORIA — WhatsApp (98) 99967-8876**
