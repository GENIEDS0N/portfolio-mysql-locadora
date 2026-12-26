# Locadora de Veículos: modelagem e análise em MySQL

Projeto de banco de dados relacional para uma locadora de veículos. Cobre modelagem, regras de negócio no banco (triggers e procedure), views analíticas e consultas de negócio com CTEs e funções de janela.

> Todos os dados são **sintéticos**. Nenhuma informação real de clientes, empresas ou veículos foi usada.

## Visão geral

| Item | Quantidade |
|---|---|
| Tabelas | 13 |
| Views | 5 |
| Stored procedures | 1 |
| Triggers | 9 |
| Locações na base | 1.201 |


## Modelo de dados

![Diagrama das tabelas](docs/diagrama-tabelas.svg)

A tabela central é `LOCACAO`, ligada a cliente, veículo, funcionário e filiais de retirada e devolução. `PAGAMENTO` e `MULTA` dependem da locação. Veículos pertencem a uma categoria (`CATEGORIA_VEICULO`) e a uma filial. As tabelas `PRECIFICACAO`, `HISTORICO_PRECO`, `MANUTENCAO`, `TIPO_MANUTENCAO` e `PRECIFICACAO_MANUTENCAO` sustentam a política de preços e o controle de manutenção.

## Views analíticas

- `VW_LOCACOES_COMPLETA`: locação com cliente, veículo, categoria, filial e funcionário.
- `VW_CLIENTES`: quantidade de locações, total gasto, ticket médio, multas e classificação por cliente.
- `VW_DESEMPENHO_FROTA`: faturamento, dias alugados, custo de manutenção e resultado operacional por veículo.
- `VW_RENTABILIDADE_VEICULO`: margem operacional e participação no faturamento da frota.
- `VW_FATURAMENTO_MENSAL`: locações, faturamento e ticket médio por mês.

## Regras de negócio no banco

As regras ficam em triggers e em uma procedure, para que valham independentemente da aplicação que grava os dados.

- `SP_REGISTRAR_DEVOLUCAO`: registra a devolução, calcula dias realizados, encerra a locação e gera multa de atraso quando a devolução passa da data prevista.
- Triggers em `LOCACAO`: validação de datas, controle de quilometragem e atualização do status do veículo. 


## Análises de negócio

Os scripts da pasta `queries/` respondem a perguntas como:

- Quais clientes têm perfil de recência, frequência e valor monetário (RFM) mais alto?
- Qual a taxa de utilização de cada veículo no período?
- Quais veículos têm faturamento e custo de manutenção acima da média da frota?
- Qual a margem operacional por veículo e por categoria?
- Como o faturamento cresce mês a mês, e qual o acumulado?
- Quais os três veículos de maior faturamento em cada categoria?

Técnicas usadas: CTEs, `RANK`/`ROW_NUMBER`/`NTILE`, `LAG`, médias com `OVER (PARTITION BY ...)` e agregação condicional.

## Teste e correção de bug em trigger

Ao testar o trigger `TRG_LOCACAO_AU_STATUS_VEICULO`, encontrei um erro de lógica: a condição misturava `AND` e `OR` sem parênteses. Por causa da precedência dos operadores, qualquer atualização em uma locação ativa marcava o veículo como `DISPONIVEL`, mesmo sem a locação ter sido encerrada.

**Como testei:** dentro de uma transação com `ROLLBACK`, coloquei o veículo como `LOCADO`, atualizei apenas a observação de uma locação ativa e comparei o status do veículo antes e depois.

| Etapa | Antes da correção | Depois da correção |
|---|---|---|
| Status do veículo antes do `UPDATE` | LOCADO | LOCADO |
| Status do veículo depois do `UPDATE` | DISPONIVEL | LOCADO |

**Correção:** o veículo só é liberado quando o status novo é `CONCLUIDA` ou `CANCELADA` e o status antigo não era nenhum dos dois. O script está em `sql/fix_trigger_status_veiculo.sql`.

## Limitações conhecidas

- A carga inicial dos dados não passou pelos triggers, então o status atual dos veículos não bate com as locações: há locações `ATIVA` cujo veículo está `DISPONIVEL`. Em um ambiente real, esse status seria acertado por um script de reconciliação.
- Os triggers de `MANUTENCAO` ainda não foram testados.


## Como executar

1. Crie o banco: `CREATE DATABASE locadora_db;`
2. Execute, nesta ordem: `sql/01_schema.sql`, `sql/02_dados.sql`, `sql/03_views.sql`, `sql/04_procedures_triggers.sql`.
3. Rode as consultas da pasta `queries/`.

Requer MySQL 8.0 ou superior. Criar triggers exige permissão de `SUPER` quando o log binário está ativo, ou `log_bin_trust_function_creators = 1`.

## Estrutura do repositório

```
├── README.md
├── docs/diagrama-tabelas.svg
├── sql/
│   ├── 01_schema.sql
│   ├── 02_dados.sql
│   ├── 03_views.sql
│   ├── 04_procedures_triggers.sql
│   └── fix_trigger_status_veiculo.sql
└── queries/ 
```

## Autor

Geniedson Moura · [LinkedIn](https://linkedin.com/in/geniedson)
