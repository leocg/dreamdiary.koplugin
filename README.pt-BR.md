# Dream Diary para KOReader

[Read in English](README.md)

Dream Diary é um diário de sonhos local e offline-first para KOReader. O objetivo principal é simples: permitir que você acorde, abra uma ação e comece a escrever antes que o sonho desapareça.

> Estado da release: a v0.1.0 está concluída. O QA automatizado passou no emulador do KOReader, e o fluxo da release foi aceito no Paperwhite alvo depois dos testes físicos de teclado, toque, persistência, privacidade e integrações.

O plugin fica fixado diretamente no menu **Tools** do KOReader, depois do BookOrbit quando ele estiver instalado ou depois do Calibre nos demais casos. Não é necessário abrir `Mais ferramentas`.

## Funcionalidades da v0.1

- Captura rápida em tela cheia, com o corpo do sonho recebendo o foco primeiro. *(Implementada no DD-P03.)*
- Armazenamento local em SQLite, sem conta, telemetria ou requests de rede no runtime.
- Dashboard, histórico paginado, detalhe, edição de corpo/data e exclusão confirmada. *(Implementados no DD-P04.)*
- Campos Title e Mood opcionais, desligados por padrão. *(Implementados no DD-P05.)*
- Três modos de data: dia de acordar, dia de dormir ou data do registro. *(Implementados no DD-P05.)*
- Inglês e português brasileiro, com detecção automática e fallback em inglês. *(Implementados no DD-P05.)*
- Menu do KOReader, ações para gesto/teclado e Quick Action do SimpleUI. *(Validado no DD-P06, incluindo inicialização sem SimpleUI.)*
- Proteção opcional por PIN com três níveis. *(Implementada no DD-P05.)*
  - **Desativado:** sem PIN.
  - **Somente histórico:** registrar continua imediato; sonhos salvos e histórico exigem o PIN.
  - **Proteção completa:** o PIN também é exigido antes de registrar.

## Capturas de tela

A validação física foi concluída em um Paperwhite usando dados fictícios. Capturas públicas não acompanham a v0.1.0; elas serão adicionadas somente a partir de uma sessão sanitizada que não possa expor conteúdo privado do diário. Capturas do emulador não são apresentadas como evidência de refresh e-ink, comportamento do toque ou tipografia final no dispositivo.

## Privacidade e PIN

No modo **Somente histórico**, `Registrar sonho` nunca terá gate de PIN. Enquanto bloqueado, o dashboard não mostrará títulos, humores, excertos ou registros recentes; oferecerá somente a captura e uma ação neutra para desbloquear o histórico.

O PIN é uma barreira de privacidade dentro do KOReader. Ele não criptografa o banco SQLite nem os backups. Alguém com acesso direto aos arquivos por USB ou SSH ainda poderá ler os dados. Criptografia do banco fica fora do escopo da v0.1.

## Compatibilidade

O primeiro alvo de release é o Kindle Paperwhite 12 Signature com KOReader v2026.03 ou versão posterior compatível. A v0.1.0 concluiu o aceite físico no Paperwhite alvo. A implementação evita verificações específicas do modelo para permitir futura expansão a outros dispositivos Kindle, Kobo, PocketBook, Android e desktop depois de testes reais.

O emulador do KOReader valida layout e lógica, não refresh e-ink, toque físico, energia, KUAL, MTP ou firmware do Kindle. Essas verificações físicas foram concluídas para a v0.1.0 no Paperwhite alvo; outros modelos permanecem não validados até serem testados.

## Instalação

Para o pacote da release v0.1.0:

1. Extraia `koreader-dream-diary-v0.1.0.zip`.
2. Copie o diretório resultante `dreamdiary.koplugin` para a pasta `plugins` do KOReader.
3. Confirme que o caminho final é `<KOReader>/plugins/dreamdiary.koplugin/main.lua`, sem uma pasta extra intermediária.
4. Reinicie o KOReader. O Dream Diary deve aparecer diretamente em **Tools**.

A atualização preserva `dreamdiary.sqlite3` e `dreamdiary_settings.lua`, pois os dados do usuário ficam fora da pasta do plugin. Faça backup dos dois arquivos antes de substituir o plugin.

## Uso

Abra **Tools → Dream Diary** para acessar o dashboard. `Registrar um sonho` abre o editor com o corpo em foco. Registros recentes abrem diretamente; `Todos os sonhos` mostra o histórico paginado completo.

O editor oculta o teclado enquanto os diálogos de Título, Humor, data, confirmação e aviso estão abertos. Use `Ocultar teclado` / `Exibir teclado` para controlá-lo manualmente sem sair do rascunho.

Duas ações gerais do KOReader ficam disponíveis para gestos e ações de sistema do SimpleUI: `Dream Diary: Dashboard` e `Dream Diary: Add new`. A segunda ignora o dashboard para oferecer o fluxo de captura mais curto.

Abra `Configurações` no final do dashboard para ajustar Title e Mood opcionais, atribuição da data, início da noite, proteção por PIN e idioma da interface.

## Backup e restauração

O Dream Diary armazena os dados no diretório de dados do KOReader:

- `dreamdiary.sqlite3`: sonhos e versão do schema;
- `dreamdiary_settings.lua`: preferências e registro derivado do PIN.

No Kindle, normalmente é o próprio diretório do KOReader, geralmente `/mnt/us/koreader/`. O local exato acompanha o diretório de dados usado pelo KOReader.

Para um backup manual consistente, encerre completamente o KOReader antes de copiar os dois arquivos. Para restaurar, encerre o KOReader, substitua os dois arquivos no mesmo diretório de dados e reinicie. O PIN protege somente a interface do plugin: o banco e suas cópias de backup não são criptografados.

## Solução de problemas

- **Plugin não aparece:** confirme que o caminho termina em `plugins/dreamdiary.koplugin/main.lua`, reinicie o KOReader e verifique o gerenciamento de plugins.
- **Teclado virtual oculto no macOS:** ative **Configurações do KOReader → Teclado → Mostrar teclado virtual** ou use **Shift + Home** com um campo de texto em foco.
- **Idioma inesperado:** selecione Automático, English ou Português (Brasil) nas configurações do Dream Diary. Automático acompanha uma localidade portuguesa do KOReader e usa inglês nos demais casos.
- **Erro de inicialização ou armazenamento:** mantenha os arquivos de dados intactos, reinicie o KOReader e examine `crash.log` no diretório de dados antes de restaurar um backup.
- **PIN esquecido:** a v0.1 não possui recuperação dentro do plugin. Substituir `dreamdiary_settings.lua` por um backup conhecido restaura as configurações; apagá-lo redefine preferências e PIN, mas não apaga `dreamdiary.sqlite3`.

## Ambiente de desenvolvimento

Este repositório foi preparado para testes com um checkout separado do KOReader. Crie um symlink do diretório de plugins de desenvolvimento do KOReader para este repositório:

```sh
ln -s /caminho/koreader-dream-diary/dreamdiary.koplugin \
  /caminho/koreader/.koreader-dev/plugins/dreamdiary.koplugin
```

Depois reinicie o KOReader ou o emulador. As duas ações do Dispatcher e toda a interface funcionam sem o SimpleUI; o SimpleUI apenas consome as ações gerais opcionais.

O emulador SDL do macOS identifica o teclado do computador como teclado físico, então o KOReader oculta o teclado virtual por padrão. Para testar o teclado na tela, ative **Configurações do KOReader → Teclado → Mostrar teclado virtual**; com um campo de texto em foco, **Shift + Home** também o alterna temporariamente. O fluxo da v0.1.0 também foi verificado em um Paperwhite físico; futuras alterações de interface devem repetir essa validação no dispositivo.

Execute a suíte automatizada pelo checkout do KOReader para usar o mesmo LuaJIT e a mesma biblioteca SQLite do plugin:

```sh
cd /caminho/para/koreader
./kodev test --busted front /caminho/para/koreader-dream-diary/spec
```

No macOS, o GNU `getopt` precisa vir antes de `/usr/bin/getopt` no `PATH`, conforme exigido pelo runner do KOReader.

Planejamento e guias internos ficam intencionalmente em `_private/`, pasta ignorada pelo Git e nunca incluída nos pacotes de release.

## Traduções

Inglês é o idioma-fonte e fallback. Português brasileiro acompanha a v0.1. O projeto usa um catálogo Gettext isolado em `dreamdiary.koplugin/locale`, portanto mudar o idioma do plugin não substitui as traduções globais do KOReader. O modo Automático usa português brasileiro quando o KOReader está em uma localidade portuguesa e inglês nos demais casos. Os arquivos POT/PO portáveis são a fonte para contribuições; um fluxo comunitário pelo Crowdin será configurado depois que as strings públicas estabilizarem.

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
