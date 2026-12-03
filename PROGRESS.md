# Progresso
2026-12-03: branch develop criada a partir de main. Leitura remota de main.dart, pubspec.yaml e README confirma Firebase inicializado, persistência web e dependências; README padrão. Auditoria integral e testes locais ainda pendentes. Nenhum resultado de teste foi confirmado nesta etapa.
## Registro por tarefa
Data | tarefa | arquivos alterados | comandos e resultados | bloqueios | PR

## 2026-12-03 — P0 · Auditoria e baseline (Issue #1)

Base auditada: `develop`, commit `51e63345414b5f809169408666762f8e0d7c0d07`. O checkout estava limpo e alinhado com a referência local `origin/develop`. Foram lidos `AGENTS.md`, `PROJECT_CONTEXT.md`, `ROADMAP.md`, `TASKS.md` e o registro anterior. A única alteração rastreada desta tarefa é em `PROGRESS.md`.

### Inventário e rotas

O repositório tem 188 arquivos versionados na base auditada. Em `lib/` há 34 arquivos Dart, incluindo três modelos, cinco serviços, 13 arquivos de telas, oito componentes compartilhados, tema, cores, configuração Firebase, entrada do app e constantes de rotas. As demais áreas incluem projetos de plataforma, assets, configuração Firebase e Supabase, dependências, documentação e um teste em `test/`.

| Módulo | Evidência no código | Lacunas e placeholders |
| --- | --- | --- |
| Inicialização e autenticação | `lib/main.dart` inicializa Firebase, configura persistência local no navegador e abre `SplashScreen`, que dá lugar a `AuthWrapper`. O wrapper usa o estado de sessão para escolher login ou dashboard. `AuthService` implementa login por e-mail/senha, saída e recuperação de senha. | Fluxo real de autenticação pendente de validação em ambiente de teste. |
| Clientes | `ClientsScreen` lista em tempo real e filtra localmente. `ClientFormScreen` cadastra sem CPF e retorna o ID. `ClientDetailsScreen` mostra dados e lista veículos associados. Listagem e veículos vinculados tratam carregamento, erro e ausência de dados. | Atualização e exclusão existem em `ClientService`, sem fluxo de tela identificado. Histórico de OS por cliente pendente. |
| Veículos | Cadastro e detalhes acessíveis a partir do cliente. `VehicleFormScreen` cria e edita, exige `clientId`, retorna o veículo salvo e dispara consulta automática de placa após digitação completa, com debounce de 800 ms. `VehicleDetailsScreen` permite editar e excluir com confirmação. | Histórico de OS por veículo pendente. Validar integridade referencial na exclusão e comportamento da consulta em ambiente de teste. |
| Ordens de serviço | A ação **Novo serviço** abre `ServiceOrderFormScreen`. O formulário oferece sugestões de clientes e dos veículos vinculados ao cliente selecionado, limpa o veículo ao trocar de cliente e reaproveita os formulários contextuais. A criação persiste `clientId`, `vehicleId` e status inicial `Aberta`. | `ServicesScreen` é um placeholder. Já há operações de listagem, consulta por ID, atualização e exclusão no serviço, ainda sem telas correspondentes. A consulta de histórico por cliente existe no serviço e não tem chamada na UI. Histórico por veículo e troca de status na UI pendentes. Validar visibilidade de **Cadastrar novo** com campo fechado e em erro, e confirmar o vínculo na gravação. |
| Orçamentos | Constantes em `AppRoutes` e card em `HomeTab`. | Sem tela, modelo ou serviço identificado. Itens, totais, aprovação e conversão em OS pendentes. |
| Agendamentos | Aba abre `AppointmentsScreen`. | Tela placeholder, sem modelo, serviço ou CRUD identificado. |
| Dashboard | `DashboardScreen` ativa abas e oferece atalhos para cliente e OS. Componentes e tema escuro/dourado estão em `lib/components/` e `lib/core/`. | Métricas e serviços recentes são estáticos. `HomeTab` contém outro conjunto de exemplos e não está conectado ao dashboard. |
| Entrega | Alvo Web configurado e README presente. | README permanece no template Flutter. |

A navegação usa `Navigator` e `MaterialPageRoute`. A barra inferior alterna Início, Clientes, Serviços e Agendamentos. Os detalhes e formulários de clientes e veículos e o formulário de OS são abertos por navegação direta. `lib/routes/app_routes.dart` define `/client-details`, `/client-form`, `/vehicle-details`, `/vehicle-form`, `/service-details`, `/service-form`, `/budget-details`, `/budget-form` e `/appointment-form`. Essas constantes não estão registradas no `MaterialApp` nem referenciadas pelos fluxos ativos.

### Modelos, serviços, regras e índices

| Modelo e serviço | Persistência e consultas |
| --- | --- |
| `ClientModel` e `ClientService` | Coleção `clients`, com nome, telefone, e-mail opcional e timestamps. Listagem por `name` e leitura por ID. |
| `VehicleModel` e `VehicleService` | Coleção `vehicles`, com `clientId`, placa, marca, modelo, ano, cor, combustível, chassi opcional e timestamps. Listagem por `brand`, leitura por ID e consulta por cliente. |
| `ServiceOrderModel` e `ServiceOrderService` | Coleção `service_orders`, com IDs do cliente e veículo, descrição, diagnóstico, serviços realizados, mecânico, status e timestamps. Listagem por `createdAt DESC`, leitura por ID e consulta por cliente. Estados declarados: Aberta, Em andamento, Aguardando peças, Concluída e Cancelada. |
| `AuthService` e `VehicleLookupService` | Firebase Auth gerencia sessão. A consulta de placas envia token Firebase à Edge Function `supabase/functions/consultar-placa/index.ts` com timeout no cliente. A função valida assinatura, emissor, audiência e presença de identificador do usuário, valida a placa e usa o segredo do fornecedor via ambiente. |

- `firebase.json` contém configuração FlutterFire. Não há regras nem índices Firestore versionados, nem configuração de emulador identificada. Regras, permissões e índices implantados seguem sem confirmação.
- Consultas compostas a verificar no Firestore: `vehicles` com `clientId ==` e `brand ASC`, e `service_orders` com `clientId ==` e `createdAt DESC`. A necessidade e disponibilidade dos índices devem ser verificadas em ambiente autorizado.
- Para a revisão de segurança, confirmar o escopo de acesso dos funcionários e a proteção dos vínculos no Firestore. A configuração local da Edge Function desativa a validação JWT no gateway Supabase e faz a validação Firebase no handler. Revisar autorização por papel e limitação de uso antes da entrega. Há metadados de vínculo do Supabase em `supabase/.temp/` versionados. Revisar sua necessidade em repositório público.
- Clientes e veículos fazem cast obrigatório de `createdAt` para `Timestamp`. A OS usa a hora atual como fallback. Validar leitura de documentos legados e timestamps pendentes. As gravações de OS passam por operações individuais e as exclusões de veículos não conferem referências a ordens.

### Baseline local

Flutter 3.47.9 e Dart 3.13.7. A primeira tentativa dos três comandos encontrou restrição de escrita no cache do SDK. A execução autorizada com acesso ao cache produziu os resultados abaixo.

| Comando | Resultado |
| --- | --- |
| `flutter analyze` | Passou. `No issues found!` |
| `flutter test` | Falhou. 0 testes passaram e 1 falhou. `test/widget_test.dart:19` espera um widget com texto `0` no teste de contador do template. A tela inicial do IronClad não contém esse contador. |
| `flutter build web` | Passou. Gerou `build/web`. A checagem preliminar de Wasm também passou. |

A auditoria foi estática, com análise, teste existente e compilação local. Login, operações remotas, consulta real de placas e execução no navegador seguem sem validação de ponta a ponta. Nenhuma configuração de produção foi alterada.

### Encaminhamento para revisão

Priorizar P1 conforme o roadmap, aproveitando o formulário, os modelos e os serviços já existentes. Completar listagem, detalhes, edição, status e histórico por cliente e veículo. Incluir a substituição do teste de contador por cobertura do app com dependências isoladas na revisão da baseline. A próxima Issue depende de aprovação do responsável pelo planejamento.

## 2026-12-03 — P1 · Ordens de serviço e histórico (Issue #2)

A `develop` foi sincronizada no commit `302ad21` após o merge autorizado do PR #8. Implementação na branch `feat/issue-2-ordens-servico`.

- A aba Serviços lista ordens em tempo real, busca por descrição, mecânico ou código e filtra pelos status existentes. A tela de detalhes mostra os vínculos e os timestamps e oferece edição e exclusão confirmada.
- O formulário existente atende criação e edição. As ações de cadastro contextual ficam disponíveis fora das sugestões, inclusive com lista vazia ou erro. A criação seleciona automaticamente o registro retornado. O cadastro de veículo exige um cliente selecionado. Trocar o cliente limpa o veículo anterior.
- Criação e edição validam em transação a existência do cliente, o vínculo do veículo e o status aceito. A criação usa timestamp do servidor e a edição preserva a data de criação e atualiza a data de alteração. Os detalhes de cliente e veículo listam as ordens vinculadas.
- Para prevenir referências órfãs, a exclusão de clientes e veículos está bloqueada na camada de serviço e a ação de excluir veículo saiu da tela. A edição do veículo preserva o cliente já vinculado. Um bloqueio condicional por consulta seguido de exclusão permitiria concorrência com a criação de OS. A liberação depende de proteção atômica no backend.
- `firestore.indexes.json` declara os índices para veículos por cliente e ordens por cliente ou veículo. A configuração foi versionada sem deploy. A disponibilidade dos índices, a autorização e as transações ainda precisam de validação em um ambiente Firebase autorizado.

| Comando | Resultado final |
| --- | --- |
| `flutter analyze` | Passou, sem apontamentos. Três avisos sobre chaves em condicionais foram corrigidos e o comando foi repetido. |
| `flutter test` | Passou, 5 testes isolados de Firebase sobre status, vínculos, listagem, busca, filtro, erro e disponibilidade do cadastro contextual. |
| `flutter build web` | Passou, gerou `build/web`. A checagem preliminar de Wasm também passou. |

A Issue #3 aguarda aprovação.

## 2026-12-03 — P2 · Orçamentos e conversão em OS (Issue #3)

A `develop` foi sincronizada em `d3c80fe` após o merge autorizado do PR #9. Implementação na branch `feat/issue-3-orcamentos`.

- O dashboard dá acesso à listagem de orçamentos com busca por item ou código, filtro por status e detalhes. O formulário permite criar e editar rascunhos com cliente, veículo do cliente e itens de serviço ou peça, com quantidade inteira positiva, preço unitário não negativo e totais em centavos inteiros.
- Fluxo adotado: rascunho editável, envio para pendente e decisão final de aprovação ou recusa. Orçamentos aprovados podem ser convertidos. A conversão solicita o mecânico responsável e usa os itens como descrição da OS. Os dados de execução da OS ficam disponíveis para preenchimento posterior.
- A conversão lê o orçamento, valida os vínculos, cria a OS e grava seu ID no orçamento na mesma transação. Novas solicitações para o mesmo orçamento retornam o ID registrado. A OS mantém o ID de origem e continua editável com o mesmo cliente e veículo. A exclusão e a alteração desses vínculos são bloqueadas na camada de serviço.
- Versionado índice da coleção `budgets` por `status` e `createdAt DESC`. A revisão do bloqueio provisório de exclusão de clientes e veículos foi registrada em P5 no `TASKS.md`. Nenhum índice, regra ou serviço foi implantado.

| Comando | Resultado final |
| --- | --- |
| `flutter analyze` | Passou sem apontamentos. Foram corrigidas duas condicionais e tratadas três ocorrências do uso de classes seladas no substituto de teste. |
| `flutter test` | Passou, 10 testes. Cobre cálculos, validação de preço e vínculo, transições, idempotência, proteção da OS vinculada e busca na tela. Na primeira rodada, três testes falharam porque o substituto de Firestore não resolvia timestamps do servidor. Os testes passaram após a correção. |
| `flutter build web` | Passou, gerou `build/web`. A checagem preliminar de Wasm também passou. |

Os testes de transação usam um substituto local que serializa commits. Permissões, execução concorrente no Firestore, índices implantados e fluxos remotos ainda precisam ser validados em um ambiente Firebase autorizado. A Issue #4 aguarda aprovação.

## 2026-12-03 — P3 · Agendamentos (Issue #4)

A `develop` foi sincronizada em `fbe6afb` após o merge autorizado do PR #10. Implementação na branch `feat/issue-4-agendamentos`.

- A aba Agendamentos exibe uma lista em tempo real ordenada por horário de início, com filtros pelo dia local de início e por status. A listagem trata carregamento, erro com nova tentativa e ausência de resultados.
- O cadastro e a edição usam os seletores de cliente e veículo compartilhados com Orçamentos. O formulário exige descrição e intervalos com fim posterior ao início. Ao mover o início, preserva a duração. A gravação valida o vínculo em transação, preserva o timestamp de criação na edição e exibe os horários no fuso local do dispositivo.
- Os detalhes mostram situação, cliente, veículo e intervalo. Concluir ou cancelar pede confirmação e preserva o registro no histórico com timestamp de encerramento. O serviço bloqueia edição e nova mudança de status após o encerramento.
- A verificação de sobreposição consulta agendamentos ativos do mesmo veículo e exclui o registro em edição. O aviso permite revisar o horário ou salvar mesmo assim. Trata-se de uma consulta anterior à gravação. Alterações concorrentes ainda podem gerar sobreposição, e uma falha na consulta é informada sem impedir a gravação. Não há restrição por capacidade da oficina.
- Os índices de `appointments` por `status/startsAt` e `vehicleId/status/startsAt` foram versionados sem deploy. Permissões, índices e consultas reais seguem pendentes de validação em um ambiente Firebase autorizado.

| Comando | Resultado final |
| --- | --- |
| `flutter analyze` | Passou sem apontamentos após corrigir duas condicionais. |
| `flutter test` | Passou, 16 testes. Os seis novos cobrem validação, sobreposição, limites do dia local, gravação e bloqueio após encerramento, vínculos e filtros na interface. Testes de transação usam um substituto local. |
| `flutter build web` | Passou. Gerou `build/web` e concluiu a checagem preliminar de Wasm. |

A Issue #5 aguarda aprovação.

## 2026-12-03 — P4 · Dashboard com dados do Firestore (Issue #5)

A `develop` foi sincronizada em `88fa8e1` após o merge autorizado do PR #11. Implementação na branch `feat/issue-5-dashboard`.

- O dashboard usa contagens agregadas do Firestore para clientes, veículos, OS ativas, orçamentos pendentes e agendamentos de hoje. OS ativas são as ordens abertas, em andamento ou aguardando peças. O indicador de agenda conta registros ainda com status Agendado cujo início está entre a meia-noite local de hoje (inclusive) e a meia-noite seguinte (exclusive).
- As listas carregam até cinco OS mais recentes, por criação decrescente, e cinco agendamentos com status Agendado cujo início é igual ou posterior ao horário da consulta, por início crescente. Os registros abrem suas telas de detalhes. Os cartões e listas exibem estados independentes de carregamento e erro, e distinguem zero ou lista vazia.
- A atualização acontece ao abrir o painel, ao voltar de uma tela aberta por ele, ao voltar ao app, à virada do dia enquanto a tela está ativa ou pelo controle de atualização. Cada atualização usa a mesma referência de horário, com consultas pontuais e sem listeners no dashboard. Alterações remotas aparecem na atualização seguinte. A interface mostra o horário da consulta.
- O `HomeTab` passou a renderizar a aba inicial existente. Dados fictícios saíram do dashboard, e o cabeçalho, os cartões, a navegação inferior e o tema preto/dourado foram reaproveitados. Permaneceram os atalhos de cadastro e foram integrados o acesso a veículos via aba de clientes e o acesso à agenda.
- O índice `appointments/status/startsAt` já versionado atende às consultas compostas do painel. As demais consultas usam índices de um campo. Nenhuma configuração foi implantada. Permissões, índices e contagens reais aguardam verificação em ambiente Firebase autorizado.

| Comando | Resultado |
| --- | --- |
| `flutter analyze` | Passou sem apontamentos. |
| `flutter test` | Passou, 21 testes, incluindo cinco novos sobre métricas, limites do dia, carregamento, erro, vazio, atualização e atalhos. O painel foi testado com respostas isoladas do Firebase. |
| `flutter build web` | Passou. Gerou `build/web` e concluiu a checagem preliminar de Wasm. |

A Issue #6 aguarda aprovação.

## 2026-12-03 — P5 · Segurança, integridade e qualidade (Issue #6)

A `develop` foi sincronizada em `c50237c` após o merge autorizado do PR #12. Implementação em `feat/issue-6-seguranca-qualidade`.

- A regra Firestore implantada foi inventariada em modo somente leitura, sem acesso a registros da aplicação. A regra existente exige autenticação e ainda não diferencia funcionários. A política candidata versionada em `firestore.rules` exige claim booleana de funcionário, nega coleções desconhecidas e valida campos, timestamps, vínculos e transições. A conversão orçamento–OS exige gravações cruzadas na mesma operação atômica e protege a referência. A exclusão de clientes e veículos continua bloqueada.
- O emulador reproduziu o limite de expressões para validar todos os itens e o total do orçamento. O formulário e as regras candidatas usam o limite testado de oito itens para novas gravações de itens. A leitura e a conversão de aprovados legados foram preservadas. A revisão de rascunhos e pendentes maiores é parte da migração antes de qualquer implantação. Também foi tratada a corrida de conversão em que a segunda solicitação recebe uma rejeição: o app só reutiliza a OS se o servidor confirmar o vínculo gravado.
- Na Edge Function candidata, validação de token e claim, origens explícitas, timeout e resposta por lista permitida de campos reduzem o acesso e a exposição de dados. Os testes do handler usam respostas sintéticas. A limitação distribuída por UID e o contrato real do fornecedor seguem pendentes. Não houve consulta à API paga. Os metadados locais do Supabase saíram do índice Git. A busca histórica por padrões comuns em 19 revisões e 238 blobs locais não indicou credenciais privilegiadas reconhecíveis. A inspeção foi limitada a esses padrões e às referências disponíveis.
- Revisados os fluxos e estados de login, clientes, veículos, OS, orçamento, agenda e dashboard no código e nas suítes locais. Foi corrigido um overflow reproduzido no dashboard a 320 px com escala de texto de 150%. Mensagens de login e recuperação deixaram de distinguir contas inexistentes e os erros internos da leitura de veículos não são mais exibidos no cliente.
- O [procedimento de segurança e validação](docs/seguranca-e-validacao.md) registra provisionamento, migração, execução local, preparação de implantação e rollback. Produção, credenciais, regras e índices implantados foram preservados.

| Verificação | Resultado |
| --- | --- |
| `flutter analyze` | Passou sem apontamentos após correção de um aviso de estilo. |
| `flutter test` | Passou, 23 testes. Inclui os novos testes de legado e de tela estreita. |
| `flutter build web` | Passou, gerou `build/web`. A checagem preliminar de Wasm também passou. |
| Firebase Auth e Firestore emulados | 7 testes passaram no projeto `demo-ironclad`, cobrindo autorização, campos e vínculos inválidos, agenda, duas conversões concorrentes sem duplicidade, consultas do dashboard e provisionamento/login de conta sintética. O Java 21 foi usado localmente. |
| Edge Function | `deno check` passou. Os 3 testes de handler passaram com dependências sintéticas, sem chamadas ao provedor. |
| Chrome headless e emuladores | A 390 × 844, com sessão sintética aberta pelo SDK, foram verificados dashboard, lista e detalhes de cliente, vínculo e detalhes de veículo, abas Serviços e Agenda. A 1440 × 900, foram verificados dashboard e acesso a Orçamentos. O formulário de login não foi automatizado com sucesso. O login e a claim foram validados separadamente pelo SDK no Auth Emulator. |

A validação de índices compostos e a confirmação em um ambiente Firebase isolado com configuração equivalente à produção seguem pendentes. A Issue #7 aguarda aprovação.

## 2026-12-03 — P6 · Documentação e entrega (Issue #7)

A `develop` foi sincronizada em `ff6589e` após o merge autorizado do PR #13. Entrega na branch `docs/issue-7-entrega`.

- README em português com escopo, requisitos acadêmicos, execução local e verificações. Os guias de arquitetura e demonstração detalham módulos, integrações, dados, fluxos, roteiro e checklist. `TASKS.md` separa entregas locais, revisão final e prontidão para produção.
- O script `npm --prefix test/firestore run seed` aceita somente o projeto fictício e endereços de loopback, usa as regras candidatas para gravar os registros e provisiona um funcionário no Auth Emulator. A conta é gerada em arquivo local ignorado pelo Git. A primeira execução criou nove registros. A repetição criou zero, e um projeto divergente foi rejeitado.
- A demonstração mantém a consulta de placa desativada, respeita o limite de oito itens e preserva registros vinculados. Os guias foram separados do procedimento de migração, autorização, validação de índices, verificação de quota e contrato do fornecedor e rollback.

| Verificação final | Resultado |
| --- | --- |
| `flutter analyze` | Passou sem apontamentos. |
| `flutter test` | Passou, 23 testes. |
| `flutter build web` | Passou. O build isolado com `IRONCLAD_EMULATORS=true` também compilou. |
| Firebase Auth e Firestore emulados | Passou, 7 testes de autorização, vínculos, transições, concorrência e integração com Auth. |
| Edge Function | `deno check` e 3 testes de handler passaram, com dependências sintéticas. |
| Chrome e emuladores | Login feito pelo formulário com a conta sintética. Em 390 × 844, foram conferidos dashboard, cliente, veículo vinculado, histórico, detalhe de OS e cancelamento com confirmação. Em 1440 × 900, foi aberto um orçamento aprovado e concluída sua conversão em OS pela interface. |
| Documentação e seed | Links internos e sintaxe do script verificados. A instalação a partir do lockfile passou usando o cache local. |

O roteiro mantém a verificação manual de operações que não foram repetidas ponta a ponta no Chrome, como todos os cadastros e edições, recusa do orçamento e a entrada pelo formulário com conta sem claim. A suíte do emulador cobre a negação de acesso. A validação de índices compostos, implantação das regras candidatas, migração de dados, quota e contrato do fornecedor permanece pendente. A conclusão da etapa acadêmica aguarda revisão final do PR para `develop`.

## 2026-12-03 — Consulta de placas · preparação da retomada

A versão candidata da Edge Function reserva a quota de forma atômica no PostgreSQL antes de consultar a Simples API. A reserva aplica limites totais e por minuto, tanto globais quanto por funcionário. Uma tentativa conta mesmo em caso de timeout. A função responde sem consultar o fornecedor quando a quota está ausente, esgotada ou indisponível. A ativação depende de configuração explícita e de saldo e limites confirmados.

A análise de tipos e os quatro testes Deno passaram. A migração SQL foi executada em PostgreSQL em memória e passou nas verificações de permissão do RPC e limites por funcionário e global. A concorrência entre conexões independentes ainda não foi validada. A versão atual do Supabase foi preservada. Nenhum crédito da Simples API foi consumido. O saldo e a franquia reais seguem sem confirmação.
