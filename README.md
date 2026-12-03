# IronClad Automotive

IronClad é um projeto acadêmico de gestão de oficinas para funcionários. A aplicação reúne clientes, veículos, ordens de serviço, orçamentos, agendamentos e um painel operacional em uma interface Flutter Web com tema preto e dourado.

**Entrega acadêmica** — execução e validação local com Firebase Emulator e dados sintéticos. A ativação das regras e da Edge Function candidatas em produção depende de uma revisão e de autorização separadas.

## Funcionalidades

| Módulo | O que demonstrar |
| --- | --- |
| Acesso | Login por e-mail e senha com Firebase Authentication. A área interna exige uma conta provisionada como funcionário. |
| Clientes e veículos | Cadastro de clientes sem CPF, pesquisa, cadastro e edição de veículos vinculados ao cliente e histórico de OS. |
| Ordens de serviço | Busca e cadastro contextual de cliente e veículo, listagem, detalhes, edição, status e histórico. |
| Orçamentos | Itens de serviço e peça, totais em centavos, envio para aprovação, aprovação ou recusa e conversão de um orçamento aprovado em uma única OS. |
| Agendamentos | Lista cronológica, filtros, cadastro, edição, conclusão e cancelamento com histórico preservado. |
| Dashboard | Contagens e listas consultadas no Firestore, com atalhos e estados de carregamento, erro e vazio. |

## Requisitos acadêmicos atendidos

- **Flutter e Dart** são usados na interface, nos modelos e nos serviços. O alvo da entrega é Web.
- **Banco remoto** é atendido pela integração com Cloud Firestore. A demonstração usa sua versão emulada para validar persistência, consultas e controles de acesso com dados sintéticos.
- **API externa** é atendida pelo fluxo de consulta de placa via Supabase Edge Function. A demonstração mantém essa chamada desativada e usa preenchimento manual. Os testes locais exercitam o handler com respostas simuladas.

## Executar a demonstração local

Use Flutter com Dart compatível com `pubspec.yaml` (Dart `^3.13.1`), Node.js e npm compatíveis com o lockfile de `test/firestore`, Firebase CLI, Java 21 e Chrome. Confira as ferramentas com `flutter doctor`, `node --version`, `firebase --version` e `java -version`. Deno é necessário para as verificações da Edge Function.

No primeiro terminal, na raiz do repositório:

```sh
flutter pub get
npm ci --prefix test/firestore
firebase emulators:start --only auth,firestore --project demo-ironclad
```

Em outro terminal, na mesma raiz:

```sh
npm --prefix test/firestore run seed
flutter run -d chrome --dart-define=IRONCLAD_EMULATORS=true
```

Abra localmente `.ironclad-demo/conta.json` e use a conta sintética na tela de login. O arquivo é gerado localmente e ignorado pelo Git. O seed provisiona a claim `employee` no Auth Emulator, cria os registros que faltam e preserva registros existentes da demonstração. Use `demo-ironclad` com Auth em `127.0.0.1:9099` e Firestore em `127.0.0.1:8080`. Mantenha a flag `IRONCLAD_EMULATORS=true` nas execuções da demo. Sem ela, o app carrega a configuração Firebase padrão.

## Verificações

```sh
flutter analyze
flutter test
flutter build web
deno check --no-lock supabase/functions/consultar-placa/index.ts
deno test --no-lock supabase/functions/consultar-placa/handler_test.ts
```

Para a suíte de regras e integração, encerre a sessão de demonstração primeiro. A suíte usa um emulador próprio e limpa os dados sintéticos do projeto entre os casos.

```sh
firebase emulators:exec --only auth,firestore --project demo-ironclad 'npm --prefix test/firestore test'
```

Para gerar um build que possa ser aberto no navegador **com os emuladores**, use `flutter build web --dart-define=IRONCLAD_EMULATORS=true` e sirva `build/web` por HTTP em loopback. A compilação local gera arquivos estáticos e não publica o site.

## Limitações e próximos passos

- Novos orçamentos e gravações de itens são limitados a **oito itens**. Os orçamentos legados maiores exigem revisão antes da migração, e o fluxo de conversão de aprovados legados continua previsto.
- Excluir clientes ou veículos está bloqueado para preservar vínculos. Uma OS convertida de orçamento também tem exclusão e troca de cliente ou veículo bloqueadas.
- O aviso de sobreposição na agenda é consultivo. A consulta de placas permanece desligada na demo. Estoque, pagamentos e emissão fiscal estão fora do MVP.
- Em produção, ainda é necessário provisionar contas de funcionários, revisar e migrar registros legados, validar índices compostos e confirmar o contrato e a quota distribuída do fornecedor de placas. A versão candidata exige autorização antes da implantação.

## Documentação

- [Arquitetura e fluxos](docs/arquitetura.md)
- [Roteiro de apresentação e checklist](docs/demonstracao.md)
- [Segurança, migração e rollback](docs/seguranca-e-validacao.md)
- [Evidências de execução](PROGRESS.md) e [tarefas do projeto](TASKS.md)
