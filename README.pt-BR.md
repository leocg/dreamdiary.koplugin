# Dream Diary para KOReader

[Read in English](README.md)

Dream Diary é um diário de sonhos local e offline-first para KOReader. O objetivo principal é simples: permitir que você acorde, abra uma ação e comece a escrever antes que o sonho desapareça.

> Estado do desenvolvimento: a v0.1 está em desenvolvimento ativo. O DD-P02 já oferece banco local, migrações, API de CRUD e regras de data do sonho testados. As telas de captura e histórico ainda não foram implementadas.

O plugin fica fixado diretamente no menu **Tools** do KOReader, depois do BookOrbit quando ele estiver instalado ou depois do Calibre nos demais casos. Não é necessário abrir `Mais ferramentas`.

## Funcionalidades planejadas para a v0.1

- Captura rápida em tela cheia, com o corpo do sonho recebendo o foco primeiro.
- Armazenamento local em SQLite, sem conta, telemetria ou requests de rede no runtime.
- Dashboard, histórico paginado, detalhe, edição e exclusão confirmada.
- Campos Title e Mood opcionais, desligados por padrão.
- Três modos de data: dia de acordar, dia de dormir ou data do registro.
- Inglês e português brasileiro, com detecção automática e fallback em inglês.
- Menu do KOReader, ações para gesto/teclado e Quick Action do SimpleUI.
- Proteção opcional por PIN com três níveis:
  - **Desativado:** sem PIN.
  - **Somente histórico:** registrar continua imediato; sonhos salvos e histórico exigem o PIN.
  - **Proteção completa:** o PIN também é exigido antes de registrar.

## Privacidade sem atrapalhar a captura

No modo **Somente histórico**, `Registrar sonho` nunca terá gate de PIN. Enquanto bloqueado, o dashboard não mostrará títulos, humores, excertos ou registros recentes; oferecerá somente a captura e uma ação neutra para desbloquear o histórico.

O PIN é uma barreira de privacidade dentro do KOReader. Ele não criptografa o banco SQLite nem os backups. Alguém com acesso direto aos arquivos por USB ou SSH ainda poderá ler os dados. Criptografia do banco fica fora do escopo da v0.1.

## Compatibilidade

O primeiro alvo de release é o Kindle Paperwhite 12 Signature com KOReader v2026.03 ou versão posterior compatível. A implementação evitará verificações específicas do modelo para permitir futura expansão a outros dispositivos Kindle, Kobo, PocketBook, Android e desktop depois de testes reais.

O emulador do KOReader valida layout e lógica, não refresh e-ink, toque físico, energia, KUAL, MTP ou firmware do Kindle. A v0.1.0 somente será publicada depois de teste em um Paperwhite físico.

## Ambiente de desenvolvimento

Este repositório foi preparado para testes com um checkout separado do KOReader. Crie um symlink do diretório de plugins de desenvolvimento do KOReader para este repositório:

```sh
ln -s /caminho/koreader-dream-diary/dreamdiary.koplugin \
  /caminho/koreader/.koreader-dev/plugins/dreamdiary.koplugin
```

Depois reinicie o KOReader ou o emulador. Durante o DD-P02, selecione **Dream Diary** diretamente no primeiro bloco do menu Tools. Uma mensagem confirma que o armazenamento local dos sonhos está pronto.

Execute a suíte automatizada pelo checkout do KOReader para usar o mesmo LuaJIT e a mesma biblioteca SQLite do plugin:

```sh
cd /caminho/para/koreader
./kodev test --busted front /caminho/para/koreader-dream-diary/spec
```

No macOS, o GNU `getopt` precisa vir antes de `/usr/bin/getopt` no `PATH`, conforme exigido pelo runner do KOReader.

Planejamento e guias internos ficam intencionalmente em `_private/`, pasta ignorada pelo Git e nunca incluída nos pacotes de release.

## Instalação

Ainda não existe release para usuários finais. Quando a v0.1.0 estiver disponível, a instalação consistirá em copiar `dreamdiary.koplugin` para a pasta `plugins` do KOReader e reiniciar o aplicativo.

## Traduções

Inglês é o idioma-fonte e fallback. Português brasileiro acompanha a v0.1. O projeto usa arquivos Gettext POT/PO portáveis; um fluxo comunitário pelo Crowdin será configurado depois que as strings públicas estabilizarem.

## Roadmap

- **v0.1:** captura e histórico locais confiáveis.
- **v0.2:** exportação, backup/restauração, busca, tags e validação em mais dispositivos.
- **v0.3:** calendário e estatísticas locais.
- **v0.4:** adaptadores de sincronização opt-in.
- **v0.5:** análise opt-in por IA com chave fornecida pelo usuário e perfis versionados de analistas.

## Contribuição e segurança

Consulte [CONTRIBUTING.md](CONTRIBUTING.md) para o fluxo de desenvolvimento local e [SECURITY.md](SECURITY.md) para a política de privacidade e vulnerabilidades.

## Licença

Dream Diary é licenciado sob a [GNU Affero General Public License v3.0](LICENSE).
