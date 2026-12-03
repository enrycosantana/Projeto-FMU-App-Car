# Roteiro de apresentação e validação

## Preparação

1. Siga a [execução local](../README.md#executar-a-demonstração-local) para iniciar Auth e Firestore com o projeto `demo-ironclad` e executar o seed.
2. Abra `.ironclad-demo/conta.json` localmente para consultar e-mail e senha. Escolha um ambiente em que essa janela fique fora da área compartilhada. A conta sintética só é provisionada no Auth Emulator.
3. Abra a aplicação com `IRONCLAD_EMULATORS=true`. O primeiro seed cria dois clientes, dois veículos, uma OS, dois orçamentos e dois agendamentos. Os registros de agenda usam o dia local da máquina do seed. Reexecutar o seed preserva registros existentes. Para descrever os estados originais do roteiro em outro dia, inicie uma sessão local nova, sem importar dados da sessão anterior.
4. Confirme a abertura em Chrome e faça o teste de login pela própria interface. O [registro de evidências](../PROGRESS.md) indica quais etapas já foram verificadas e quais exigem repetição manual.

## Apresentação sugerida (6 a 8 minutos)

| Tempo | Ação e resultado esperado |
| --- | --- |
| 1 min | Explique o problema da oficina, o alvo Flutter Web, o Firestore como banco e a Edge Function como integração de placa. Faça login com a conta sintética e mostre as métricas do dashboard. |
| 1 min | Abra **Clientes**, pesquise **Cliente Alfa (Demo)**, mostre **Marca Alfa Modelo A** e abra os detalhes e o histórico. Cadastre um cliente sintético adicional ou um veículo ligado a um cliente existente. Preencha a placa manualmente no modo emulador. |
| 1 min | Abra **Serviços**, crie uma OS com cliente e veículo selecionados e informe descrição e mecânico. Edite o status e mostre a mesma OS no histórico. Para demonstrar exclusão, use uma OS autônoma de teste. |
| 1–2 min | Abra **Orçamentos** pelo dashboard. O seed inclui um pendente e um aprovado com total de **R$ 160,00**. Mostre os itens, aprove ou recuse o pendente e converta o aprovado informando o mecânico. Reabra o orçamento e use **Abrir ordem de serviço** para verificar o mesmo vínculo. |
| 1 min | Abra **Agenda**, filtre por data e status, agende um atendimento futuro com um cliente e seu veículo e ajuste o intervalo. Cancele com confirmação e mostre o registro no filtro Cancelado. Apresente o aviso de sobreposição como informação para decisão. |
| 1 min | Volte ao dashboard e atualize. Mostre o impacto das alterações e apresente a evidência das suítes, o isolamento da demo e as pendências de produção. |

## Checklist manual

Use registros sintéticos em todos os passos. Anote a data, navegador, resolução e o resultado observado.

- [ ] Login pela interface com a conta do seed. Tentar entrada inválida, entrar com a senha correta e sair. Confirmar que uma conta autenticada sem claim fica sem acesso à área interna.
- [ ] Criar um cliente, pesquisar pelo nome e abrir seus detalhes. Confirmar que o formulário dispensa CPF.
- [ ] Criar e editar um veículo pela ficha do cliente. Confirmar o vínculo e o preenchimento manual da placa no modo emulador.
- [ ] Criar uma OS, validar sugestões, cadastrar um cliente ou veículo no fluxo, editar campos e status e conferir os dois históricos. Confirmar a exclusão usando uma OS autônoma de teste.
- [ ] Criar e editar um orçamento em rascunho. Conferir preço, quantidade, total, envio para Pendente, aprovação e recusa em registros distintos. Converter um aprovado e confirmar que a ação de abrir a OS retorna o mesmo registro.
- [ ] Criar e editar um agendamento futuro. Conferir data e hora locais, filtros, aviso de sobreposição e cancelamento ou conclusão com histórico preservado.
- [ ] Verificar contagens, listas, detalhes e atalhos do dashboard, inclusive atualização após mudança no fluxo.
- [ ] Repetir a navegação em largura de celular e desktop, verificando rolagem e alcance dos botões.
- [ ] Conferir as evidências de teste e build no [PROGRESS.md](../PROGRESS.md) e explicitar as pendências de implantação à banca.

A cobrança de chamadas do fornecedor é evitada mantendo a consulta desligada no emulador. O roteiro usa dados fictícios e não inclui dados de clientes reais.
