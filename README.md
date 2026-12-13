# Detecção de golpes no Pix: pipeline de dados

Pipeline que analisa 6,3 milhões de transações de um banco fictício e classifica cada uma em risco alto, médio ou baixo de golpe, a partir de padrões encontrados nos próprios dados.

## Problema

Golpes por transferência causam prejuízo direto para clientes e bancos. Encontrar padrões de golpe permite bloquear ou revisar uma transação suspeita antes que o dinheiro saia da conta.

## Dados

- Fonte: [PaySim, no Kaggle](https://www.kaggle.com/datasets/ealaxi/paysim1). São dados fictícios, gerados por um simulador a partir de transações reais de um serviço de dinheiro pelo celular. Dados reais de banco são privados e difíceis de conseguir.
- O PaySim não é Pix, mas simula o mesmo tipo de operação: transferências instantâneas pelo celular.
- 6.362.620 transações em 30 dias (744 horas).
- Limitações:
  - As colunas de saldo não são confiáveis nas fraudes, segundo o aviso do próprio dataset.
  - Os clientes quase não se repetem, então não dá para analisar o histórico de cada um.

## Exploração: o que os dados mostraram

1. **A fraude só acontece em dois tipos de transação.** Das 8.213 fraudes, 4.097 são TRANSFER e 4.116 são CASH_OUT. Os outros três tipos (CASH_IN, DEBIT e PAYMENT) não têm nenhuma fraude.
2. **A madrugada tem a maior proporção de fraude.** A quantidade de fraudes é parecida em todas as horas (de 274 a 375), mas de madrugada quase ninguém faz transação. Por isso, a proporção sobe: às 5h, 22,3% das transações são fraude; às 4h, 22,1%; às 19h, só 0,05%.
   - Limitação: no simulador, os golpistas agem no mesmo ritmo a qualquer hora. Não dá para saber se isso vale para golpes reais.
3. **Fraudes têm valores maiores.** A média das fraudes é 1.467.967, cerca de 8 vezes a média das transações normais (178.197).
4. **Clientes e contas que recebem quase não se repetem.** Nenhuma vítima sofreu mais de uma fraude, e só 44 contas receberam duas fraudes. Por isso não dá para criar regras pelo histórico do cliente nem identificar contas laranja.

### Regras definidas a partir disso

- Tipo: TRANSFER ou CASH_OUT.
- Valor: acima de 1.000.000.
- Horário: das 3h às 6h (risco alto) ou às 2h e 7h (risco médio).

## Pipeline

Arquitetura em três camadas, com dbt e DuckDB:

| Camada | O que faz                                                                                                     | Linhas    |
| ------ | ------------------------------------------------------------------------------------------------------------- | --------- |
| Bronze | Carrega o CSV sem alterações                                                                                  | 6.362.620 |
| Silver | Remove as 4 colunas de saldo e 16 transações de valor 0 (não movimentam dinheiro; provável erro do simulador) | 6.362.604 |
| Gold   | Cria a coluna `risk_level` (alto, medio, baixo)                                                               | 6.362.604 |

## Resultados

| risk_level | Fraudes | Normais   | % de fraude |
| ---------- | ------- | --------- | ----------- |
| alto       | 454     | 80        | 85,02%      |
| medio      | 233     | 209       | 52,71%      |
| baixo      | 7.510   | 6.354.118 | 0,12%       |

- Regra antiga do banco (transferências acima de 200.000): pegou 16 das 8.213 fraudes.
- Minhas regras (alto + médio): pegaram 687 fraudes, com 289 transações normais marcadas por engano.
- As 16 transações de valor zero, marcadas como fraude na base original, foram excluídas da análise por não movimentarem dinheiro. Por isso, o total de fraudes considerado é 8.197, e não 8.213.

### Limitação: as fraudes que as regras não pegam

As regras pegam 687 das 8.197 fraudes (8%). As outras 7.510 ficam com risco baixo:

- 2.019 tinham valor acima de 1 milhão, mas não aconteceram de madrugada;
- 5.491 tinham valor de até 1 milhão.

Testei um nível para valores acima de 1 milhão em qualquer horário, mas ele marcaria cerca de 63 transações normais para cada fraude, então ficou de fora.

## Testes

10 testes de qualidade, rodados com `dbt test`:

- nenhuma coluna obrigatória vazia;
- `type` só com os 5 tipos do PaySim;
- `isFraud` só com 0 ou 1;
- `risk_level` só com alto, medio ou baixo;
- nenhuma transação de valor 0 depois da limpeza;
- `step` entre 1 e 744, ou seja, nenhuma transação fora das horas da simulação.

## Como rodar

1. Clone o repositório.
2. Baixe o CSV do [PaySim no Kaggle](https://www.kaggle.com/datasets/ealaxi/paysim1) e coloque na pasta principal do projeto.
3. Crie e ative o ambiente virtual e instale o dbt:
   ```
   python -m venv .venv
   .venv\Scripts\Activate.ps1
   pip install dbt-duckdb
   ```
4. Rode o pipeline e os testes:
   ```
   cd pix_fraud
   dbt run
   dbt test
   ```

## Tecnologias

SQL, DuckDB, dbt, Python.

## Próximos passos

- Refazer a exploração com pandas.
- Agendar o pipeline com Airflow, para rodar e testar automaticamente.
