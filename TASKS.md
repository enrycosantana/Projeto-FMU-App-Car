# Tarefas do IronClad

As marcações representam a entrega no código e a evidência local. A aprovação acadêmica final e a prontidão para produção são acompanhadas separadamente.

## Entregas do MVP

- [x] **P0 Auditoria.** Inventário de módulos, rotas, modelos, serviços, regras, índices e placeholders. Baseline registrada no PR #8.
- [x] **P1 Ordens de serviço e histórico.** Cadastro contextual, validação de vínculos, listagem, detalhes, edição, status, exclusão de OS autônoma e histórico por cliente e veículo. PR #9.
- [x] **P2 Orçamentos.** Itens de serviço e peça, cálculo em centavos, aprovação ou recusa e conversão em OS sem duplicidade. PR #10.
- [x] **P3 Agendamentos.** Cadastro, intervalos locais, filtros, edição, conclusão e cancelamento com preservação do histórico. PR #11.
- [x] **P4 Dashboard.** Contagens e listas do Firestore, atualização, atalhos e estados de carregamento, erro e vazio. PR #12.
- [x] **P5 Segurança e qualidade.** Regras candidatas, revisão da Edge Function, testes de autorização, integridade e responsividade, com dados isolados do ambiente real. PR #13.
- [x] **P6 Documentação e entrega.** README, arquitetura, requisitos acadêmicos, execução local, seed, roteiro, checklist e evidências finais da Issue #7.
- [ ] **Revisão acadêmica final.** PR da Issue #7 para `develop`. A aprovação da entrega fica com o responsável pela revisão.

## Pendências antes de uma implantação

- [ ] Provisionar funcionários autorizados, auditar dados legados e preparar a migração, inclusive para orçamentos acima do limite de oito itens.
- [ ] Validar regras, permissões, concorrência e índices compostos em um ambiente Firebase autorizado e equivalente ao alvo.
- [ ] Confirmar o contrato do fornecedor de placas, configurar origens autorizadas, gerenciar segredos e validar quota distribuída.
- [ ] Revisar uma estratégia atômica para eventual arquivamento ou exclusão de clientes e veículos, preservando o histórico.
- [ ] Obter autorização específica para implantação e validar o procedimento de rollback.

Consulte as [evidências de execução](PROGRESS.md) e o [procedimento de segurança](docs/seguranca-e-validacao.md).
