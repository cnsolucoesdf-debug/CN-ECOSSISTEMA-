# CN RAIZ — LAB/APPS PREFLIGHT — 2026-08-25 03:07 BRT

## Escopo
Inventário READ_ONLY do laboratório Windows para converter itens observados em evidência confirmada sem alterar produção.

## Evidência local
- TXT: `C:\Users\Usuario\Documents\CN_RAIZ\LAB_PREFLIGHT\CN_LAB_PREFLIGHT_20260825-030707.txt`
- SHA256 TXT: `7F8EB5A427DC25F968BF5E7955AABA7AD6F25D61E48C60FB13F6F437A8EFD23E`
- JSON: `C:\Users\Usuario\Documents\CN_RAIZ\LAB_PREFLIGHT\CN_LAB_PREFLIGHT_20260825-030707.json`
- SHA256 JSON: `7E495EE763265442DE3FE1EAF869E852702F8EC5CFA00AAB823C91E30AA3A4BF`

## Probes
- machine: PASS
- tools: PASS
- start_apps: PASS
- network: PASS
- processes: PASS

## Ferramentas confirmadas
- Python 3.12: CONFIRMED em `C:\Users\Usuario\AppData\Local\Programs\Python\Python312\python.exe`
- Python Launcher (`py`): CONFIRMED em `C:\Users\Usuario\AppData\Local\Programs\Python\Launcher\py.exe`
- Windows PowerShell 5.1: CONFIRMED em `C:\WINDOWS\System32\WindowsPowerShell\v1.0\powershell.exe`

## Ferramentas não encontradas no PATH nesta sondagem
- Git: MISSING_IN_PATH
- Node.js: MISSING_IN_PATH
- npm: MISSING_IN_PATH
- PowerShell 7 (`pwsh`): MISSING_IN_PATH

Importante: MISSING_IN_PATH não equivale automaticamente a desinstalado. Pode existir instalado fora do PATH ou apenas como atalho/integração de outra aplicação.

## Aplicativos confirmados no Menu Iniciar
- Mandrack — CN Ecossistema: CONFIRMED_START_APP
- CN CRM Premium — AYSHA MOURA: CONFIRMED_START_APP
- ChatGPT: CONFIRMED_START_APP
- ChatGPT Classic: CONFIRMED_START_APP
- Claude: CONFIRMED_START_APP
- Copilot: CONFIRMED_START_APP
- GitHub Copilot: CONFIRMED_START_APP
- Interviewer Copilot: CONFIRMED_START_APP
- Microsoft 365 Copilot: CONFIRMED_START_APP
- Google Drive: CONFIRMED_START_APP
- Fing: CONFIRMED_START_APP
- Inno Setup: CONFIRMED_START_APP

## Não encontrados no Menu Iniciar nesta sondagem
- Assistência Rápida / Quick Assist: NOT_FOUND_START_APP
- Conexão de Área de Trabalho Remota / Remote Desktop: NOT_FOUND_START_APP

## Estado ainda não comprovado
O relatório TXT não inclui os detalhes de `network.listeners` nem `process_hints`; portanto não declarar nenhum componente como RUNNING ou LISTENING até revisar o JSON.

## Segurança
- uninstall_performed=false
- firewall_changed=false
- process_killed=false
- secrets_read=false
- destructive_action=false
- produção: NO-GO

## Classificação CN RAIZ
- Inventário de aplicações: CONFIRMED
- Inventário de ferramentas: CONFIRMED com lacunas de PATH
- Execução real do M@NDR@CK: NOT_TESTED
- Execução real do CN CRM/Aysha: NOT_TESTED
- API/PWA/Telegram: NOT_TESTED
- Listeners/processos: NOT_VERIFIED a partir do TXT

## Próximo passo único
Ler apenas as seções `network.listeners`, `network.ipv4` e `process_hints` do JSON local para confirmar serviços/processos e identificar se existe endpoint local do M@NDR@CK ou CRM antes de instalar ou alterar qualquer dependência.
