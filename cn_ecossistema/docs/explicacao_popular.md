# O CN Ecossistema explicado sem termo técnico

**CN Soluções & Assessoria**

Este texto é para quem vai *usar* ou *decidir sobre* o sistema — não para quem
vai programá-lo. Nenhuma palavra em inglês, nenhuma sigla sem tradução.

---

## O problema que o sistema resolve

Quando uma empresa precisa provar alguma coisa — que um serviço foi feito, que
um arquivo existia daquele jeito naquele dia, que ninguém mexeu numa evidência —
ela normalmente tem só a própria palavra. E a palavra de quem tem interesse na
causa vale pouco.

O CN Ecossistema serve para transformar "eu garanto que foi assim" em "aqui está
a prova de que foi assim, e qualquer um pode conferir".

---

## A ideia do livro de registro que não apaga

Imagine um livro de cartório onde:

1. cada página nova traz, escrito nela, um resumo da página anterior;
2. as páginas são numeradas em sequência;
3. não existe borracha, e arrancar uma folha é visível de longe.

Se alguém arrancar a página 7, a página 8 vai citar um resumo que não bate com a
página 6. O buraco aparece sozinho. Não é preciso confiar em ninguém — é só
conferir.

É exatamente isso que o sistema faz. O "resumo" é um código de 64 caracteres que
o computador calcula a partir do conteúdo. Mudou uma vírgula, o código muda
inteiro. Esse código tem um nome técnico (SHA-256), mas o que ele é, na prática,
é uma impressão digital do texto.

---

## A caixa lacrada — cadeia de custódia

A lei brasileira (Código de Processo Penal, artigo 158-B) lista dez momentos
pelos quais uma evidência passa: desde o instante em que alguém a reconhece até
o dia em que ela é descartada.

O sistema exige um registro em cada um desses dez momentos, e cada registro
anota:

- **quem** estava com a evidência;
- **quando**, com data e hora;
- **a impressão digital antes** e **depois** de cada manuseio.

E aqui está a parte que faz diferença no tribunal: **o sistema recusa o registro
se a impressão digital não bater com a do momento anterior.** Ou seja, ele não
deixa a inconsistência entrar. Não é um erro que a defesa descobre seis meses
depois — é um registro que simplesmente não foi aceito na hora.

---

## Carimbo do tempo: provando *quando*

Dizer "esse arquivo é de 3 de março" é fácil. Provar é outra coisa — a data do
computador pode ser mudada por qualquer um.

Por isso o sistema usa dois carimbos independentes:

- **um cartório digital** (padrão internacional RFC 3161) que assina a data;
- **um registro em blockchain** (OpenTimestamps), que é uma espécie de mural
  público mundial onde ninguém consegue apagar nada.

Com os dois, a data deixa de depender da boa-fé de quem guarda o arquivo.

---

## Quem vê o quê

Cada pessoa recebe um **papel**, e o papel define o que ela alcança:

| Papel | Alcance |
|---|---|
| Administrador | Tudo, dentro da própria empresa |
| Perito | Evidências e cadeia de custódia |
| Operador | Ordens de serviço e prestadores |
| Auditor | Lê o livro de registro inteiro, mas não escreve nada |
| Perfil restrito | Leitura mínima, e cada acesso fica registrado |

Duas empresas diferentes que usem o mesmo sistema **nunca** enxergam os dados
uma da outra. O bloqueio é do próprio banco de dados, não de uma tela que
esconde informação. Mesmo um erro de programação no aplicativo não fura essa
barreira.

---

## O que o sistema NÃO faz — e isso é proposital

Ele **não** grava a tela de ninguém.
Ele **não** liga câmera nem microfone.
Ele **não** rastreia localização.
Ele **não** registra o que a pessoa digita.

Isso não é uma limitação técnica que um dia será resolvida. É uma decisão de
projeto, e ela tem motivo jurídico: a Constituição, no artigo 5º, inciso LVI,
diz que prova obtida por meio ilícito não vale em juízo. **Prova escondida é
prova perdida.** Um sistema que grava às escondidas produz material que o juiz
manda desentranhar do processo — ou seja, trabalho jogado fora, com risco de
responsabilização para quem gravou.

Quando alguém entra com uma senha secundária — a tal "chave errada" —, o sistema
não começa a espionar. Ele abre um **perfil restrito**, com acesso mínimo, e
anota o acesso no livro de registro. Transparente e utilizável.

---

## A nota dos prestadores

O sistema calcula uma nota de 0 a 100 para cada prestador de serviço, olhando
quatro coisas:

| O que olha | Peso |
|---|---|
| Cumpriu o prazo? | 30% |
| Ficou dentro do orçamento? | 25% |
| Foi bem avaliado? | 30% |
| Precisou refazer o serviço? | 15% |

Dois cuidados importantes:

- **Prestador novo não é punido por falta de histórico.** Onde não há dado, a
  nota fica no meio do caminho, neutra.
- **A nota nunca vem sozinha.** Vem sempre com os quatro itens separados e com
  um aviso de confiança: se o prestador fez poucos serviços, o relatório diz que
  a nota ainda não se sustenta. Um número de 0 a 100 sem contexto não se defende
  numa reunião — os quatro itens, sim.

---

## Em uma frase

O CN Ecossistema é um livro de registro que não apaga, aplicado ao trabalho da
empresa e às evidências que ela guarda, construído para que qualquer afirmação
possa ser conferida por terceiros — inclusive por quem duvida dela.

---

**CN SOLUÇÕES & ASSESSORIA — WhatsApp (98) 99967-8876**
