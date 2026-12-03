# Segurança e validação do IronClad

Revisão P5 da Issue #6. A validação usa o projeto fictício `demo-ironclad`, dados sintéticos e serviços em loopback.

## Estado observado e política proposta

- A revisão somente leitura da release padrão do Firestore encontrou acesso baseado na presença de autenticação, sem separação de funcionários. A consulta recuperou apenas metadados e o código da regra, sem ler documentos ou contas.
- As regras versionadas negam coleções desconhecidas e exigem a claim booleana `employee: true` para as coleções da oficina. O escopo do MVP é uma única oficina e os funcionários provisionados compartilham acesso aos registros operacionais. O app exibe acesso restrito quando a sessão não tem a claim.
- Escritas validam campos, tipos, timestamps do servidor, vínculo entre cliente e veículo, status e alterações permitidas. A OS originada de orçamento exige gravações cruzadas com `getAfter()` na mesma operação atômica e preserva os vínculos. O cancelamento preserva a agenda. Exclusão de clientes e veículos continua bloqueada, pois a política ainda não tem um procedimento atômico para remover ou arquivar entidades com referências.
- A validação de itens e soma de orçamento nas regras tem um limite operacional de oito itens por criação ou edição. Documentos legados seguem legíveis. Rascunhos e pendentes maiores requerem revisão antes da aplicação das regras. Orçamentos já aprovados podem ser convertidos após validação no serviço, que ainda aceita até o limite anterior para esse fluxo. [Limites e condições de regras](https://firebase.google.com/docs/firestore/security/rules-conditions)
- Consultas e regras foram confrontadas com os índices em `firestore.indexes.json`. O emulador executa consultas sem exigir índices compostos, portanto o resultado local não certifica a disponibilidade desses índices em produção. [Diferenças do Firestore Emulator](https://firebase.google.com/docs/emulator-suite/connect_firestore)

## Edge Function e credenciais

- A implementação candidata valida assinatura RS256, emissor, audiência e claims temporais do Firebase ID token. Aceita somente funcionários provisionados, aplica lista explícita de origens Web, limita o tempo de chamada ao fornecedor e retorna apenas os campos lidos pelo formulário de veículos. Eventos de erro são registrados sem dados do fornecedor, placa ou autenticação. [Validação de ID tokens](https://firebase.google.com/docs/auth/admin/verify-id-tokens)
- A revisão identificou falta de limitação distribuída por funcionário na consulta paga. A implementação trata a resposta de limite do fornecedor. Antes de liberar a versão candidata, configurar e testar quota por UID e limite global em um componente compartilhado entre instâncias, além de acompanhar custo e taxa de respostas 429.
- Configuração de implantação da função: `FIREBASE_PROJECT_ID`, `ALLOWED_WEB_ORIGINS` com origens exatas separadas por vírgula e `SIMPLES_API_KEY` no gestor de segredos. A verificação de gateway do Supabase permanece desativada para que o handler valide o token Firebase. Claims removidas deixam de autorizar após atualização ou expiração do token. Para revogação emergencial, adotar verificação de revogação em serviço confiável.
- Uma busca por padrões conhecidos nos blobs das referências Git locais não indicou chaves privadas, tokens privilegiados reconhecíveis ou o segredo literal do fornecedor. Essa busca tem cobertura limitada a essas referências e padrões. A configuração pública dos SDKs continua necessária para o cliente. Os metadados `supabase/.temp/` foram retirados do índice Git e ignorados. A ação preserva os arquivos de trabalho locais e as revisões históricas.

## Executar localmente

Requisitos: Flutter, Firebase CLI, Node.js compatível com o lockfile e Java 21. A configuração padrão do Flutter continua carregando o projeto configurado. Para apontar explicitamente para o emulador, use a flag nos comandos abaixo.

```sh
npm ci --prefix test/firestore
firebase emulators:exec --only auth,firestore --project demo-ironclad 'npm --prefix test/firestore test'
flutter analyze
flutter test
flutter build web
```

Para uma revisão manual com Auth e Firestore locais, execute em terminais separados:

```sh
firebase emulators:start --only auth,firestore --project demo-ironclad
flutter run -d chrome --dart-define=IRONCLAD_EMULATORS=true
```

Use o [seed da demonstração](../README.md#executar-a-demonstração-local), que provisiona uma conta sintética com a claim `employee` no Auth Emulator. A suíte Node também verifica o provisionamento pela interface administrativa local. A consulta de placas fica desativada no modo emulador. Inclua uma conta sem claim nos testes de acesso e confira login, clientes, veículos via cliente, OS, orçamentos, agenda e dashboard em larguras de celular e desktop.

## Preparação para uma implantação autorizada

1. Em ambiente isolado, inventariar contas de funcionários e obter a lista aprovada por quem administra a oficina. Provisionar a claim booleana somente via Admin SDK em contexto administrativo, preservando claims existentes. Conferir usuários inativos e desprovisionamento. Após alteração, renovar o token ou sair e entrar. [Custom claims](https://firebase.google.com/docs/auth/admin/custom-claims)
2. Auditar documentos existentes em ambiente autorizado antes da aplicação das regras, incluindo timestamps, vínculos, status e totais. Separar os orçamentos legados que excedem o limite, verificar valores e decidir sua regularização com o responsável. Usar uma migração idempotente com simulação, backup e contagens agregadas, sem reatribuir dados de clientes automaticamente.
3. Guardar a versão da release Firestore ativa e o inventário dos índices implantados em local privado. Aplicar índices aprovados primeiro no ambiente isolado, aguardar disponibilidade e verificar todas as consultas, inclusive contagens do dashboard. Repetir testes com funcionário, pessoa autenticada sem claim e sessão ausente.
4. Após aprovação e confirmação do provisionamento, coordenar a ativação das regras e a entrega do app com o gate de acesso. Verificar acessos de funcionários reais autorizados sem usar registros de clientes como dados de teste. A função de placas tem liberação separada e depende de origens, segredos, quota e validação do contrato com o fornecedor.
5. Se houver regressão, suspender a liberação e revisar o provisionamento e os documentos incompatíveis. Preparar uma regra de contingência previamente validada que preserve a restrição a funcionários. Restaurar uma release mais permissiva exigiria decisão explícita de segurança do proprietário. Manter índices existentes durante a janela de rollback e reverter apenas a alteração aprovada. A versão anterior do app e a da função devem permanecer disponíveis para reversão independente.

O PR prepara configurações, testes e procedimento. Nenhuma regra, índice, alteração de conta ou versão da função foi aplicada à produção.

## Quota para a retomada da consulta

A migração `supabase/migrations/20261203210000_plate_lookup_quota.sql` cria um RPC acessível somente ao papel de serviço. O handler reserva uma tentativa antes da chamada externa. O limite total é cumulativo e não reinicia automaticamente. A janela de um minuto é móvel. Configure `PLATE_QUOTA_GLOBAL_TOTAL`, `PLATE_QUOTA_EMPLOYEE_TOTAL`, `PLATE_QUOTA_GLOBAL_MINUTE` e `PLATE_QUOTA_EMPLOYEE_MINUTE` de acordo com a disponibilidade e os limites confirmados. Um timeout mantém a reserva porque a consulta pode ter sido processada pelo fornecedor.

A versão candidata só envia consultas quando `PLATE_LOOKUP_ENABLED=true` e a quota está disponível. Em caso de regressão, defina essa variável como `false` para suspender a chamada externa preservando a autorização e o preenchimento manual. A [consulta de saldo da Simples API](https://simplesapi.com.br/docs) é gratuita e pode ser usada com a chave existente. Confirme também a franquia e os limites no painel. A instalação da migração e a ativação ainda estão pendentes.
