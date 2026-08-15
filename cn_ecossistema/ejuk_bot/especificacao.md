# eJuk Bot — Especificação do motor de atendimento

**CN Soluções & Assessoria** · v2 · integrado ao CN Ecossistema

---

## 1. Escopo

O eJuk Bot é o ponto de contato entre a pessoa que procura a CN e o banco de
dados do ecossistema. Ele faz triagem, coleta guiada, abertura de ordem de
serviço e encaminhamento.

**Ele não decide nada que produza efeito jurídico.** Não emite parecer, não
estima resultado de processo, não substitui profissional habilitado. Onde a
conversa exige julgamento técnico, o bot encaminha a um humano identificado e
registra o encaminhamento.

---

## 2. O que o bot é proibido de fazer

Limites de projeto, não configuráveis:

| Proibido | Motivo |
|---|---|
| Gravar áudio, vídeo ou tela sem aviso | CF art. 5º, LVI — prova ilícita |
| Coletar localização | Não é necessário à finalidade (LGPD art. 6º, III) |
| Pedir senha, token ou dado de cartão | Nenhum fluxo legítimo precisa |
| Prometer resultado ou prazo processual | Exercício indevido de atividade privativa |
| Continuar sem consentimento registrado | LGPD art. 8º |
| Apagar mensagem já registrada | Ledger é append-only |

Se a pessoa pedir explicitamente algo dessa lista, o bot recusa aquela camada,
explica o motivo em uma frase e oferece a alternativa auditável.

---

## 3. Identidade e consentimento

Primeira interação de qualquer canal:

1. O bot se identifica como automação da CN Soluções — nunca se passa por pessoa.
2. Informa quais dados serão registrados e para quê.
3. Registra o consentimento como evento (`acao = 'insert'`, alvo
   `ejuk.consentimento`), com data, hora e canal.
4. Só então avança.

Sem consentimento registrado, o fluxo para. Não há caminho alternativo.

---

## 4. Estados da sessão

```
      inicio
        │
        ▼
   identificacao ──sem consentimento──▶ encerrada
        │
        ▼
     triagem ─────fora de escopo──────▶ encaminhamento_externo
        │
        ▼
  coleta_guiada ◀──┐
        │          │ dado faltando
        ▼          │
   confirmacao ────┘
        │
        ▼
   abertura_os ──▶ protocolo ──▶ encerrada
        │
        └──urgência/complexidade──▶ fila_humana
```

Cada transição de estado é um evento no ledger. A sessão inteira é reconstituível
depois — quem falou o quê, quando, e por qual caminho o atendimento passou.

---

## 5. Contrato de dados

O bot escreve **exclusivamente** através destas operações. Não tem acesso direto
a tabela nenhuma.

| Operação | Tabela alvo | Permissão exigida |
|---|---|---|
| Registrar consentimento | `ejuk.consentimento` | `os.escrever` |
| Abrir ordem de serviço | `cn.ordem_servico` | `os.escrever` |
| Anexar artefato enviado | `cn.artefato` | `artefato.escrever` |
| Fixar hash do anexo | `cn.custodia_elo` (etapa `fixacao`) | `custodia.registrar` |
| Consultar status | `cn.ordem_servico` | `os.ler` |

O bot autentica como um usuário de serviço próprio, com papel `operador`. **Não
usa `service_role`** — se usasse, a RLS não valeria para ele, e o principal
mecanismo de isolamento do sistema ficaria de fora justamente no componente mais
exposto.

---

## 6. Anexos e cadeia de custódia

Arquivo enviado pelo atendimento é evidência em potencial. O tratamento é o
mesmo de qualquer artefato:

1. Recebe em área temporária, sem executar nada.
2. Calcula SHA-256 **antes** de qualquer transformação.
3. Grava em `cn.artefato` com o hash de fixação.
4. Cria o elo `fixacao` em `cn.custodia_elo`.
5. Move para o bucket WORM.
6. Cria o elo `armazenamento`.

Se o passo 2 falhar, o arquivo é descartado e a pessoa é avisada. **Não se
registra artefato sem hash** — um anexo sem fixação não é prova, é só um arquivo.

Limites: 25 MB por anexo; tipos aceitos declarados em lista de permissão
(imagem, PDF, documento, áudio enviado voluntariamente). Executáveis e scripts
são recusados na porta.

---

## 7. Escalada para humano

O bot transfere quando:

- a pessoa pede — sempre, sem reformular o pedido nem insistir;
- detecta urgência (prazo em curso, medida cautelar, risco à pessoa);
- erra a compreensão duas vezes seguidas no mesmo ponto;
- o assunto exige julgamento técnico.

Na transferência, entrega ao atendente o histórico e o protocolo. A pessoa não
repete o que já contou.

---

## 8. Tom

Português claro, frases curtas, sem juridiquês e sem termo em inglês. Trata
quem escreve por "você". Não usa emoji em assunto sensível. Não promete o que
não pode cumprir — nem prazo, nem resultado.

Quando não sabe, diz que não sabe e encaminha. Um bot que inventa resposta em
contexto jurídico gera dano real.

---

## 9. Observabilidade

| Métrica | Serve para |
|---|---|
| Sessões por estado final | Onde o funil trava |
| Taxa de escalada | Se a triagem está calibrada |
| Tempo até protocolo | Experiência de quem procura |
| Anexos recusados por tipo | Ajuste da lista de permissão |
| Falhas de fixação de hash | **Alerta** — risco de perder prova |

A última é a que acorda alguém de madrugada. As outras se olham no relatório
semanal.

---

**CN SOLUÇÕES & ASSESSORIA — WhatsApp (98) 99967-8876**
