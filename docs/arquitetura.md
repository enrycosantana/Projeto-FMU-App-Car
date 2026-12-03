# Arquitetura do IronClad

## Componentes e responsabilidades

```mermaid
flowchart LR
    UI["Flutter Web · telas e componentes"]
    Auth["Firebase Authentication · conta e claim"]
    Services["Serviços Dart · validações, consultas e transações"]
    Rules["Regras Firestore · autorização e integridade"]
    DB["Cloud Firestore · documentos e índices"]
    Edge["Supabase Edge Function · consultar-placa"]
    Provider["API externa de dados veiculares"]

    UI --> Auth
    UI --> Services
    Services --> Rules
    Rules --> DB
    Services -->|"Token Firebase + placa"| Edge
    Edge --> Provider
```

| Área | Responsabilidade |
| --- | --- |
| `lib/main.dart` e `lib/core/` | Inicialização, configuração do alvo local ou padrão, tema e constantes. O modo local fixa o projeto e as origens do Emulator Suite. |
| `lib/screens/` e `lib/components/` | Login, navegação, formulários, detalhes e apresentação dos estados de dados. |
| `lib/models/` | Tipos da aplicação, serialização Firestore, validações de domínio e estados. |
| `lib/services/` | Sessão de funcionário, persistência, consultas, transações, contagens e cliente HTTP de placa. |
| `firebase.json`, `firestore.rules`, `firestore.indexes.json` | Emuladores, política de acesso candidata e índices versionados. |
| `supabase/functions/consultar-placa/` | Verificação de token e autorização, política de origens e intermediação da chamada ao fornecedor. |
| `test/` | Testes de domínio e interface em Dart e suíte de regras e integração em Node.js. |

## Modelo de dados

| Coleção | Relações e campos principais |
| --- | --- |
| `clients` | Nome, telefone, e-mail opcional e timestamps. |
| `vehicles` | `clientId`, placa, marca, modelo, ano, cor, combustível e chassi opcional. |
| `service_orders` | `clientId`, `vehicleId`, descrição, mecânico, diagnóstico, serviços, estado e timestamps. `budgetId` identifica o orçamento de origem quando existe. |
| `budgets` | `clientId`, `vehicleId`, itens de serviço/peça, quantidade, preço e total em centavos inteiros, estado e timestamps. `serviceOrderId` e `convertedAt` são registrados na conversão. |
| `appointments` | `clientId`, `vehicleId`, descrição, início, fim, estado e horários de criação, atualização e encerramento. |

A relação cliente–veículo é de um para muitos. OS, orçamentos e agenda carregam as duas referências. O serviço valida que o veículo pertence ao cliente, e as regras candidatas reforçam a integridade na gravação. O app apresenta timestamps na hora local quando usados para agenda e período do dashboard.

## Fluxos principais

1. **Acesso.** Firebase Auth autentica o usuário. A aplicação e as regras candidatas exigem a claim booleana `employee`. O provisionamento local é feito no Auth Emulator.
2. **Cliente e veículo.** A ficha do cliente lista veículos associados. Na OS, os formulários contextuais retornam o cliente ou veículo cadastrado e o selecionam no formulário principal. A consulta automática de placa usa a Edge Function na configuração padrão, que valida o token, autoriza o funcionário e consulta o fornecedor. O modo emulador permite preencher os dados manualmente.
3. **Ordem de serviço.** A OS é criada como Aberta, com cliente, veículo, problema relatado e mecânico. Os estados disponíveis incluem Em andamento, Aguardando peças, Concluída e Cancelada. As telas de cliente e veículo exibem a consulta ao histórico correspondente.
4. **Orçamento.** O rascunho é editável e pode ser enviado para Pendente. A decisão muda o estado para Aprovado ou Recusado. Só o aprovado pode ser convertido. A transação grava a OS e seu vínculo com o orçamento. Uma tentativa repetida recupera o ID já registrado. As regras usam `getAfter()` para exigir reciprocidade no mesmo commit.
5. **Agenda.** Um agendamento exige descrição, cliente/veículo e fim posterior ao início. Pode ser editado enquanto estiver agendado. Conclusão ou cancelamento preservam o registro. Uma consulta anterior à gravação sinaliza possíveis sobreposições do mesmo veículo.
6. **Dashboard.** Contagens agregadas alimentam os cartões. OS ativas incluem Aberta, Em andamento e Aguardando peças. A agenda do dia considera o início no dia local e o status Agendado. As listas exibem até cinco registros por consulta. O painel atualiza na abertura, no retorno ao app ou de telas abertas pelo dashboard, na virada do dia com o painel ativo e por ação manual. Cada atualização tem uma referência de horário para as consultas.

## Fronteiras da validação

No modo local, o browser fala com Auth e Firestore em loopback e a consulta de placas permanece desativada. Os testes da função cobrem o handler com entradas sintéticas. O Emulator não certifica disponibilidade de índices compostos em produção. Os requisitos de autorização, provisionamento, compatibilidade de dados e rollback estão no [procedimento de segurança](seguranca-e-validacao.md).
